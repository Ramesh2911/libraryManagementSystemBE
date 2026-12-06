import { z } from 'zod';

export const PAYMENT_METHODS = ['upi', 'cash', 'card', 'bank_transfer'] as const;
export const EXPENSE_PERIODS = ['all', 'today', 'this_week', 'this_month', 'custom'] as const;

const isoDateTime = z
  .string()
  .datetime({ offset: true })
  .or(z.string().datetime());

const dateOnly = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'YYYY-MM-DD');

const positiveAmount = z.number().positive('Amount must be greater than zero');

export const createExpenseSchema = z.object({
  amount: positiveAmount,
  category_id: z.string().min(1, 'category_id is required'),
  payment_method: z.enum(PAYMENT_METHODS, 'Invalid payment_method'),
  expense_date: isoDateTime,
  description: z.string().optional(),
});

export type CreateExpenseInput = z.infer<typeof createExpenseSchema>;

// PATCH: all fields optional, at least one required (expense_management_api.md §7)
export const updateExpenseSchema = z
  .object({
    amount: positiveAmount.optional(),
    category_id: z.string().min(1).optional(),
    payment_method: z.enum(PAYMENT_METHODS, 'Invalid payment_method').optional(),
    expense_date: isoDateTime.optional(),
    description: z.string().optional(),
  })
  .refine((v) => Object.keys(v).length > 0, {
    message: 'At least one field is required',
  });

export type UpdateExpenseInput = z.infer<typeof updateExpenseSchema>;

export const listExpensesQuerySchema = z.object({
  search: z.string().optional(),
  category_id: z.string().optional(),
  category: z.string().optional(),
  payment_method: z.enum(PAYMENT_METHODS).optional(),
  period: z.enum(EXPENSE_PERIODS).optional(),
  from_date: dateOnly.optional(),
  to_date: dateOnly.optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

export type ListExpensesQuery = z.infer<typeof listExpensesQuerySchema>;

export const expenseSummaryQuerySchema = z.object({
  period: z.enum(EXPENSE_PERIODS).optional(),
  from_date: dateOnly.optional(),
  to_date: dateOnly.optional(),
});

export type ExpenseSummaryQuery = z.infer<typeof expenseSummaryQuerySchema>;

export const createCategorySchema = z.object({
  name: z.string().trim().min(1, 'name is required'),
});

export type CreateCategoryInput = z.infer<typeof createCategorySchema>;
