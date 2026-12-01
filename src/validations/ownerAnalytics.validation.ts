import { z } from 'zod';
import { PERIODS } from '../utils/period';

const dateStr = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be YYYY-MM-DD');

export const analyticsQuerySchema = z
  .object({
    period: z.enum(PERIODS).optional(),
    fromDate: dateStr.optional(),
    toDate: dateStr.optional(),
    branchIds: z.string().optional(),
    timezone: z.string().optional(),
  })
  .superRefine((val, ctx) => {
    if (val.period === 'custom') {
      if (!val.fromDate) {
        ctx.addIssue({ code: 'custom', path: ['fromDate'], message: 'fromDate required for custom period' });
      }
      if (!val.toDate) {
        ctx.addIssue({ code: 'custom', path: ['toDate'], message: 'toDate required for custom period' });
      }
    }
    if (val.fromDate && val.toDate && val.fromDate > val.toDate) {
      ctx.addIssue({ code: 'custom', path: ['fromDate'], message: 'fromDate must be before or equal to toDate' });
    }
  });

export type AnalyticsQuery = z.infer<typeof analyticsQuerySchema>;

export const balanceExportQuerySchema = analyticsQuerySchema.extend({
  format: z.literal('xlsx'),
});

export type BalanceExportQuery = z.infer<typeof balanceExportQuerySchema>;

export const analyticsExportQuerySchema = analyticsQuerySchema.extend({
  format: z.enum(['xlsx', 'json', 'pdf']),
});

export type AnalyticsExportQuery = z.infer<typeof analyticsExportQuerySchema>;
