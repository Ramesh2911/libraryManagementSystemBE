import { z } from 'zod';
import { uuidField } from './common';

const CATEGORY_VALUES = ['seat_booking', 'seat_change', 'membership_renewal', 'support_issue'] as const;

/** GET /owner/student-requests */
export const studentRequestListQuerySchema = z.object({
  category: z.enum(CATEGORY_VALUES).optional(),
  status: z.enum(['all', 'pending', 'approved', 'rejected', 'resolved']).default('all'),
  search: z.string().trim().optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  sortOrder: z.enum(['asc', 'desc']).default('desc'),
});

/** POST /owner/student-requests/{requestId}/approve */
export const approveRequestSchema = z.object({
  notes: z.string().trim().max(500).optional(),
  decision: z
    .object({
      seatId: uuidField('Invalid seatId').optional(),
      plan: z.string().trim().min(1).max(60).optional(),
      effectiveDate: z
        .string()
        .trim()
        .regex(/^\d{4}-\d{2}-\d{2}$/, 'effectiveDate must be YYYY-MM-DD')
        .optional(),
    })
    .optional(),
});

/** POST /owner/student-requests/{requestId}/reject */
export const rejectRequestSchema = z.object({
  reason: z.string().trim().min(3, 'A rejection reason is required'),
  notes: z.string().trim().max(500).optional(),
});

/** POST /owner/student-requests/{requestId}/resolve */
export const resolveRequestSchema = z.object({
  resolution: z.string().trim().min(3, 'A resolution is required'),
  notes: z.string().trim().max(500).optional(),
});
