import { Request, Response } from 'express';
import { getTenantPrisma } from '../config/prisma';
import { createCategorySchema } from '../validations/expense.validation';
import { ok, fail, FieldError } from '../utils/response';

// Built-in categories from expense_management_api.md §9.1 (per-tenant seeded)
export const BUILTIN_CATEGORIES = [
  { code: 'category_electricity', name: 'Electricity & Power' },
  { code: 'category_rent', name: 'Rent' },
  { code: 'category_wifi', name: 'WiFi / Internet' },
  { code: 'category_stationery', name: 'Stationery' },
  { code: 'category_maintenance', name: 'Maintenance' },
] as const;

// Lazy-seed the 5 built-ins for a tenant (idempotent; safe to call from any handler)
export async function ensureBuiltInCategories(prisma: any, tenantId: string): Promise<void> {
  const count = await prisma.expenseCategory.count({ where: { tenant_id: tenantId } });
  if (count > 0) return;
  await prisma.expenseCategory.createMany({
    data: BUILTIN_CATEGORIES.map((c) => ({
      tenant_id: tenantId,
      name: c.name,
      is_custom: false,
      is_active: true,
    })),
  });
}

function toApiCategory(c: any) {
  return {
    id: c.expense_category_id,
    name: c.name,
    is_custom: c.is_custom,
    is_active: c.is_active,
  };
}

// GET /expense-categories - doc §9.1: data is a bare array
export const getExpenseCategories = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    await ensureBuiltInCategories(prisma, tenantId);
    const categories = await prisma.expenseCategory.findMany({
      where: { tenant_id: tenantId },
      orderBy: [{ is_custom: 'asc' }, { createdAt: 'asc' }],
    });

    return ok(res, categories.map(toApiCategory), 'Expense categories fetched successfully');
  } catch (error: any) {
    return fail(res, 'Failed to fetch expense categories', 500);
  }
};

// POST /expense-categories - doc §9.2: custom category
export const createExpenseCategory = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const parsed = createCategorySchema.safeParse(req.body);
    if (!parsed.success) {
      const errors: FieldError[] = parsed.error.issues.map((i) => ({
        field: i.path.join('.') || 'body',
        message: i.message,
      }));
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', errors);
    }

    await ensureBuiltInCategories(prisma, tenantId);

    const name = parsed.data.name;
    const existing = await prisma.expenseCategory.findFirst({
      where: { tenant_id: tenantId, name: { equals: name, mode: 'insensitive' } },
    });
    if (existing) {
      return fail(res, 'Category already exists', 400, 'VALIDATION_FAILED', [
        { field: 'name', message: 'Category already exists' },
      ]);
    }

    const category = await prisma.expenseCategory.create({
      data: { tenant_id: tenantId, name, is_custom: true, is_active: true },
    });

    return ok(res, toApiCategory(category), 'Expense category created successfully', 201);
  } catch (error: any) {
    return fail(res, 'Failed to create expense category', 500);
  }
};

// DELETE /expense-categories/{id} - doc §9.3: custom only;
// referenced by expenses -> deactivate (not removed); unreferenced -> hard delete
export const deleteExpenseCategory = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const id = req.params.id as string;

    const category = await prisma.expenseCategory.findFirst({
      where: { expense_category_id: id, tenant_id: tenantId },
    });
    if (!category) {
      return fail(res, 'Expense category not found', 404, 'CATEGORY_NOT_FOUND');
    }
    if (!category.is_custom) {
      return fail(res, 'Built-in categories cannot be deleted', 400, 'CATEGORY_NOT_DELETABLE');
    }

    const referenced = await prisma.expense.count({
      where: { category_id: id, deleted_at: null },
    });

    if (referenced > 0) {
      // In use: deactivate instead of removing (keeps history intact)
      const updated = await prisma.expenseCategory.update({
        where: { expense_category_id: id },
        data: { is_active: false },
      });
      return ok(res, toApiCategory(updated), 'Expense category deactivated successfully');
    }

    await prisma.expenseCategory.delete({ where: { expense_category_id: id } });
    return ok(res, { id, deleted: true }, 'Expense category deleted successfully');
  } catch (error: any) {
    return fail(res, 'Failed to delete expense category', 500);
  }
};
