import { Request, Response } from 'express';
import path from 'path';
import fs from 'fs';
import crypto from 'crypto';
import multer from 'multer';
import { getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import {
  createExpenseSchema,
  updateExpenseSchema,
  listExpensesQuerySchema,
  expenseSummaryQuerySchema,
} from '../validations/expense.validation';
import { ok, fail, FieldError } from '../utils/response';
import { ensureBuiltInCategories } from './expenseCategory.controller';
import { istDayStart, parseDateOnlyIST, money, percent } from '../utils/period';

// ---------------------------------------------------------------------------
// Upload (receipt): same rules as student ID proof - PNG/JPG/WEBP/PDF, 5MB
// ---------------------------------------------------------------------------
const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const uploadReceipt = multer({
  storage: multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, UPLOAD_DIR),
    filename: (_req, file, cb) => {
      const ext = path.extname(file.originalname).toLowerCase();
      cb(null, `receipt_${Date.now()}_${crypto.randomBytes(4).toString('hex')}${ext}`);
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const okMime = /^(image\/(png|jpe?g|webp)|application\/pdf)$/.test(file.mimetype);
    if (!okMime) return cb(new Error('Only PNG/JPG/WEBP images or PDF are allowed'));
    cb(null, true);
  },
}).single('file');

function absoluteUrl(req: Request, pathname: string): string {
  const base = process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;
  return `${base}${pathname}`;
}

function zodFieldErrors(error: any): FieldError[] {
  return (error.issues ?? []).map((i: any) => ({
    field: i.path?.join('.') || 'body',
    message: i.message,
  }));
}

// Doc-exact expense shape (expense_management_api.md §3/4/6) - created_by omitted per examples
function toApiExpense(e: any, categoryName: string, req: Request) {
  return {
    id: e.expense_id,
    amount: e.amount,
    category_id: e.category_id,
    category_name: categoryName,
    payment_method: e.payment_method,
    expense_date: e.transaction_date.toISOString(),
    description: e.description ?? null,
    receipt_url: e.receipt_file_id
      ? absoluteUrl(req, `/uploads/${e.receipt_file_id}`)
      : null,
    created_at: e.createdAt.toISOString(),
    updated_at: e.updatedAt.toISOString(),
  };
}

// Period filter (doc: all | today | this_week | this_month | custom + from_date/to_date).
// Default when omitted: all (matches Manage Expenses screen default).
function resolveExpensePeriod(q: {
  period?: string;
  from_date?: string;
  to_date?: string;
}): { start?: Date; end?: Date; error?: FieldError } {
  const now = new Date();
  const period = q.period ?? 'all';

  if (period === 'all') return {};

  if (period === 'custom') {
    if (!q.from_date || !q.to_date) {
      return {
        error: { field: 'from_date', message: 'from_date and to_date are required for custom period' },
      };
    }
    const start = parseDateOnlyIST(q.from_date);
    const end = new Date(parseDateOnlyIST(q.to_date).getTime() + 86400000);
    if (start.getTime() >= end.getTime()) {
      return { error: { field: 'to_date', message: 'to_date must be on or after from_date' } };
    }
    return { start, end };
  }

  if (period === 'today') {
    const start = istDayStart(now);
    return { start, end: new Date(start.getTime() + 86400000) };
  }

  if (period === 'this_week') {
    const todayStart = istDayStart(now);
    const dow = (todayStart.getUTCDay() + 6) % 7; // Monday = 0 (IST calendar)
    const start = new Date(todayStart.getTime() - dow * 86400000);
    return { start, end: new Date(start.getTime() + 7 * 86400000) };
  }

  // this_month
  const todayStart = istDayStart(now);
  const start = parseDateOnlyIST(
    `${todayStart.getUTCFullYear()}-${String(todayStart.getUTCMonth() + 1).padStart(2, '0')}-01`
  );
  return { start, end: new Date(todayStart.getTime() + 86400000) };
}

// Active library: redis active_hub switch, else tenant's first active library
async function resolveLibraryId(prisma: any, tenantId: string): Promise<string | null> {
  try {
    const cached = await redis.get(`active_hub:${tenantId}`);
    if (cached) {
      const lib = await prisma.library.findFirst({
        where: { library_id: cached, tenant_id: tenantId, status: 'active' },
      });
      if (lib) return lib.library_id;
    }
  } catch {
    // redis unavailable - fall through to first library
  }
  const first = await prisma.library.findFirst({
    where: { tenant_id: tenantId, status: 'active' },
    orderBy: { createdAt: 'asc' },
  });
  return first?.library_id ?? null;
}

// id -> name map for response category_name (lazy-seeds built-ins first)
async function categoryNames(prisma: any, tenantId: string): Promise<Map<string, string>> {
  await ensureBuiltInCategories(prisma, tenantId);
  const rows = await prisma.expenseCategory.findMany({
    where: { tenant_id: tenantId },
    select: { expense_category_id: true, name: true },
  });
  return new Map(rows.map((r: any) => [r.expense_category_id, r.name]));
}

// Validate category_id belongs to tenant + is active; returns field error when invalid
async function validateCategory(
  prisma: any,
  tenantId: string,
  categoryId: string
): Promise<{ category?: any; error?: FieldError }> {
  const cat = await prisma.expenseCategory.findFirst({
    where: { expense_category_id: categoryId, tenant_id: tenantId },
  });
  if (!cat) {
    return { error: { field: 'category_id', message: 'Category not found' } };
  }
  if (!cat.is_active) {
    return { error: { field: 'category_id', message: 'Category is not active' } };
  }
  return { category: cat };
}

// ---------------------------------------------------------------------------
// 1) POST /api/v1/expenses - create
// ---------------------------------------------------------------------------
export const createExpense = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const actorId = req.user?.sub as string;
    const prisma = getTenantPrisma(tenantId);

    const parsed = createExpenseSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(parsed.error));
    }
    const data = parsed.data;

    const catCheck = await validateCategory(prisma, tenantId, data.category_id);
    if (catCheck.error) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [catCheck.error]);
    }

    const libraryId = await resolveLibraryId(prisma, tenantId);
    if (!libraryId) return fail(res, 'No library configured for this tenant', 400, 'NO_LIBRARY');

    const expense = await prisma.expense.create({
      data: {
        tenant_id: tenantId,
        library_id: libraryId,
        category_id: data.category_id,
        category: catCheck.category.name,
        amount: data.amount,
        transaction_date: new Date(data.expense_date),
        payment_method: data.payment_method,
        description: data.description,
        status: 'POSTED',
        created_by: actorId,
      },
    });

    return ok(res, toApiExpense(expense, catCheck.category.name, req), 'Expense created successfully', 201);
  } catch (error: any) {
    return fail(res, 'Failed to create expense', 500);
  }
};

// ---------------------------------------------------------------------------
// 2) GET /api/v1/expenses - list with filters + pagination
// ---------------------------------------------------------------------------
export const listExpenses = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const parsed = listExpensesQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(parsed.error));
    }
    const q = parsed.data;

    const period = resolveExpensePeriod(q);
    if (period.error) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [period.error]);
    }

    const names = await categoryNames(prisma, tenantId);

    const where: any = {
      tenant_id: tenantId,
      status: 'POSTED',
      deleted_at: null,
    };
    if (q.category_id) where.category_id = q.category_id;
    if (q.payment_method) where.payment_method = q.payment_method;
    if (period.start && period.end) {
      where.transaction_date = { gte: period.start, lt: period.end };
    }

    // category name filter (alternative to id) - resolve names to ids
    let categoryIds: string[] | undefined;
    if (q.category) {
      const rows = await prisma.expenseCategory.findMany({
        where: {
          tenant_id: tenantId,
          name: { equals: q.category, mode: 'insensitive' },
        },
        select: { expense_category_id: true },
      });
      categoryIds = rows.map((r: any) => r.expense_category_id);
      if (categoryIds.length === 0) categoryIds = ['__none__']; // no match
      where.category_id = { in: categoryIds };
    }

    if (q.search) {
      const s = q.search;
      // match description OR category name (via category ids)
      const named = await prisma.expenseCategory.findMany({
        where: { tenant_id: tenantId, name: { contains: s, mode: 'insensitive' } },
        select: { expense_category_id: true },
      });
      const namedIds = named.map((r: any) => r.expense_category_id);
      where.OR = [
        { description: { contains: s, mode: 'insensitive' } },
        ...(namedIds.length ? [{ category_id: { in: namedIds } }] : []),
      ];
    }

    const total = await prisma.expense.count({ where });
    const items = await prisma.expense.findMany({
      where,
      orderBy: { transaction_date: 'desc' },
      skip: (q.page - 1) * q.limit,
      take: q.limit,
    });

    return ok(
      res,
      {
        items: items.map((e: any) =>
          toApiExpense(e, e.category_id ? names.get(e.category_id) ?? e.category : e.category, req)
        ),
        pagination: {
          page: q.page,
          limit: q.limit,
          total,
          total_pages: Math.max(1, Math.ceil(total / q.limit)),
        },
      },
      'Expenses fetched successfully'
    );
  } catch (error: any) {
    return fail(res, 'Failed to fetch expenses', 500);
  }
};

// ---------------------------------------------------------------------------
// 3) GET /api/v1/expenses/summary - totals + budget (static /summary before /:id)
// ---------------------------------------------------------------------------
export const expenseSummary = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const parsed = expenseSummaryQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(parsed.error));
    }

    const period = resolveExpensePeriod(parsed.data);
    if (period.error) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [period.error]);
    }

    const base: any = { tenant_id: tenantId, status: 'POSTED', deleted_at: null };
    if (period.start && period.end) {
      base.transaction_date = { gte: period.start, lt: period.end };
    }

    // Sequential (pool connection_limit=5) - never Promise.all
    const aggAll = await prisma.expense.aggregate({
      where: base,
      _sum: { amount: true },
      _count: true,
    });
    const aggCash = await prisma.expense.aggregate({
      where: { ...base, payment_method: 'cash' },
      _sum: { amount: true },
    });
    const aggOnline = await prisma.expense.aggregate({
      where: { ...base, payment_method: { in: ['upi', 'card', 'bank_transfer'] } },
      _sum: { amount: true },
    });

    const libraryId = await resolveLibraryId(prisma, tenantId);
    const library = libraryId
      ? await prisma.library.findFirst({
          where: { library_id: libraryId, tenant_id: tenantId },
          select: { monthly_budget: true },
        })
      : null;

    const totalSpend = money(aggAll._sum.amount);
    const budgetAmount = library?.monthly_budget ?? null;

    return ok(
      res,
      {
        total_spend: totalSpend,
        cash_total: money(aggCash._sum.amount),
        online_total: money(aggOnline._sum.amount),
        total_entries: aggAll._count,
        budget_amount: budgetAmount,
        spent_percentage:
          budgetAmount && budgetAmount > 0 ? percent(totalSpend, budgetAmount) : null,
      },
      'Expense summary fetched successfully'
    );
  } catch (error: any) {
    return fail(res, 'Failed to fetch expense summary', 500);
  }
};

// ---------------------------------------------------------------------------
// 4) GET /api/v1/expenses/{id} - view one
// ---------------------------------------------------------------------------
export const getExpense = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const expenseId = req.params.id as string;

    const expense = await prisma.expense.findFirst({
      where: { expense_id: expenseId, tenant_id: tenantId, deleted_at: null },
    });
    if (!expense) return fail(res, 'Expense not found', 404, 'EXPENSE_NOT_FOUND');

    const names = await categoryNames(prisma, tenantId);
    const name = expense.category_id
      ? names.get(expense.category_id) ?? expense.category
      : expense.category;

    return ok(res, toApiExpense(expense, name, req), 'Expense details fetched successfully');
  } catch (error: any) {
    return fail(res, 'Failed to fetch expense', 500);
  }
};

// ---------------------------------------------------------------------------
// 5) PATCH /api/v1/expenses/{id} - partial update (>= 1 field)
// ---------------------------------------------------------------------------
export const updateExpense = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const expenseId = req.params.id as string;

    const parsed = updateExpenseSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(parsed.error));
    }
    const data = parsed.data;

    const expense = await prisma.expense.findFirst({
      where: { expense_id: expenseId, tenant_id: tenantId, deleted_at: null },
    });
    if (!expense) return fail(res, 'Expense not found', 404, 'EXPENSE_NOT_FOUND');

    let categoryName = expense.category;
    if (data.category_id) {
      const catCheck = await validateCategory(prisma, tenantId, data.category_id);
      if (catCheck.error) {
        return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [catCheck.error]);
      }
      categoryName = catCheck.category.name;
    }

    const updateData: any = {};
    if (data.amount !== undefined) updateData.amount = data.amount;
    if (data.category_id !== undefined) {
      updateData.category_id = data.category_id;
      updateData.category = categoryName;
    }
    if (data.payment_method !== undefined) updateData.payment_method = data.payment_method;
    if (data.expense_date !== undefined) updateData.transaction_date = new Date(data.expense_date);
    if (data.description !== undefined) updateData.description = data.description;

    const updated = await prisma.expense.update({
      where: { expense_id: expense.expense_id },
      data: updateData,
    });

    return ok(res, toApiExpense(updated, categoryName, req), 'Expense updated successfully');
  } catch (error: any) {
    return fail(res, 'Failed to update expense', 500);
  }
};

// ---------------------------------------------------------------------------
// 6) DELETE /api/v1/expenses/{id} - soft delete
// ---------------------------------------------------------------------------
export const deleteExpense = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const expenseId = req.params.id as string;

    const expense = await prisma.expense.findFirst({
      where: { expense_id: expenseId, tenant_id: tenantId, deleted_at: null },
    });
    if (!expense) return fail(res, 'Expense not found', 404, 'EXPENSE_NOT_FOUND');

    await prisma.expense.update({
      where: { expense_id: expense.expense_id },
      data: { deleted_at: new Date() },
    });

    return ok(res, { id: expense.expense_id, deleted: true }, 'Expense deleted successfully');
  } catch (error: any) {
    return fail(res, 'Failed to delete expense', 500);
  }
};

// ---------------------------------------------------------------------------
// 7) POST /api/v1/expenses/{id}/receipt - multipart receipt upload
// ---------------------------------------------------------------------------
export const uploadExpenseReceipt = (req: Request, res: Response) => {
  uploadReceipt(req, res, async (err: any) => {
    if (err) return fail(res, err.message || 'Upload failed', 400, 'UPLOAD_FAILED');
    if (!req.file) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [
        { field: 'file', message: 'file is required' },
      ]);
    }

    try {
      const tenantId = req.tenantId!;
      const prisma = getTenantPrisma(tenantId);
      const expenseId = req.params.id as string;

      const expense = await prisma.expense.findFirst({
        where: { expense_id: expenseId, tenant_id: tenantId, deleted_at: null },
      });
      if (!expense) return fail(res, 'Expense not found', 404, 'EXPENSE_NOT_FOUND');

      await prisma.expense.update({
        where: { expense_id: expense.expense_id },
        data: { receipt_file_id: req.file.filename },
      });

      return ok(
        res,
        {
          expense_id: expense.expense_id,
          receipt_url: absoluteUrl(req, `/uploads/${req.file.filename}`),
        },
        'Receipt uploaded successfully'
      );
    } catch (error: any) {
      return fail(res, 'Failed to save receipt', 500);
    }
  });
};
