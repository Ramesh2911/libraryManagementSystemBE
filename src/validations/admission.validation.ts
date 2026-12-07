import { z } from 'zod';
import { uuidField } from './common';

const dateOnly = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Invalid date format. Use YYYY-MM-DD');

// API 7 — POST /admissions (New Admission flow, doc contract)
export const createAdmissionSchema = z.object({
  studentId: uuidField('Invalid student ID'),
  libraryId: uuidField('Invalid library ID'),
  floorId: uuidField('Invalid floor ID'),
  roomId: uuidField('Invalid room ID'),
  seatId: uuidField('Invalid seat ID'),
  membershipPlanId: uuidField('Invalid membership plan ID'),
  timeSlot: z.enum(['FULL_DAY', 'HALF_DAY']),
  session: z.enum(['MORNING', 'EVENING']).optional(),
  startDate: dateOnly,
});

// API 8 — POST /admissions/:id/payments
export const submitAdmissionPaymentSchema = z
  .object({
    paymentMethod: z.enum(['CASH', 'ONLINE']),
    amountReceived: z.number().positive().optional(), // CASH
    amount: z.number().positive().optional(), // ONLINE (not implemented yet)
    currency: z.string().optional(),
    returnUrl: z.string().optional(),
    idempotencyKey: z.string().min(1).optional(),
  })
  .superRefine((val, ctx) => {
    if (val.paymentMethod === 'CASH' && (val.amountReceived === undefined || val.amountReceived <= 0)) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['amountReceived'],
        message: 'amountReceived is required for CASH payment',
      });
    }
  });

// API 4/5 — seat chart / seat details query
export const seatAvailabilityQuerySchema = z.object({
  startDate: dateOnly,
  endDate: dateOnly,
});

// API 6 — membership plans query
export const membershipPlansQuerySchema = z.object({
  roomTypeId: uuidField('Invalid room type ID'),
  shiftType: z.enum(['FULL_DAY', 'HALF_DAY']),
  status: z.string().optional(),
});

export const cancelAdmissionSchema = z.object({
  cancellation_reason: z.string().optional(),
});
