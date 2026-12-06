import { z } from 'zod';
import { uuidField } from './common';

const dateField = z
  .string()
  .trim()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be YYYY-MM-DD');

const timeField = z
  .string()
  .trim()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Time must be HH:MM');

export const PLAN_CODES = [
  'one_day',
  'monthly',
  'quarterly',
  'half_yearly',
  'yearly',
  'manual',
] as const;

/** GET /owner/admissions/rooms?floorNumber=&roomType= */
export const admissionRoomsQuerySchema = z.object({
  floorNumber: z.coerce.number().int().min(0).optional(),
  roomType: z.string().trim().min(1).optional(),
});

/** GET /owner/admissions/seats?roomId=&startDate=&endDate=&timeSlot= */
export const admissionSeatsQuerySchema = z.object({
  roomId: uuidField('Invalid roomId'),
  startDate: dateField,
  endDate: dateField,
  timeSlot: z.enum(['full_day', 'half_day']).default('full_day'),
});

/** POST /owner/admissions/fee-quote */
export const feeQuoteSchema = z
  .object({
    roomType: z.string().trim().min(1).optional(),
    plan: z.enum(PLAN_CODES),
    timeSlot: z.enum(['full_day', 'half_day']).default('full_day'),
    startDate: dateField,
    endDate: dateField,
    halfDayTiming: z
      .object({ start: timeField, end: timeField })
      .optional(),
    manualPlan: z
      .object({
        name: z.string().trim().min(1),
        fee: z.number().positive('fee must be positive'),
        securityDeposit: z.number().min(0).default(0),
      })
      .optional(),
  })
  .refine((d) => d.plan !== 'manual' || !!d.manualPlan, {
    message: 'manualPlan is required for manual plan',
    path: ['manualPlan'],
  })
  .refine((d) => d.endDate >= d.startDate, {
    message: 'endDate must be on or after startDate',
    path: ['endDate'],
  })
  .refine((d) => !d.halfDayTiming || d.halfDayTiming.start < d.halfDayTiming.end, {
    message: 'halfDayTiming.start must be before halfDayTiming.end',
    path: ['halfDayTiming'],
  });

export type FeeQuoteInput = z.infer<typeof feeQuoteSchema>;

/** POST /owner/admissions (draft + seat reservation) */
export const createOwnerAdmissionSchema = z
  .object({
    studentId: uuidField('Invalid studentId'),
    seatId: uuidField('Invalid seatId'),
    quoteId: z.string().trim().min(4, 'quoteId is required'),
    plan: z.enum(PLAN_CODES),
    timeSlot: z.enum(['full_day', 'half_day']).default('full_day'),
    startDate: dateField,
    endDate: dateField,
    halfDayTiming: z
      .object({ start: timeField, end: timeField })
      .optional(),
    notes: z.string().trim().max(500).optional(),
  })
  .refine((d) => d.endDate >= d.startDate, {
    message: 'endDate must be on or after startDate',
    path: ['endDate'],
  });

export type CreateOwnerAdmissionInput = z.infer<typeof createOwnerAdmissionSchema>;
