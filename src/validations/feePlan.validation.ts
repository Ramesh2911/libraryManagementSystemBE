import { z } from 'zod';
import { uuidField } from './common';

export const createFeePlanSchema = z.object({
  library_id: uuidField('Invalid library ID'),
  name: z.string().min(1, 'Name is required'),
  billing_period: z.enum(['MONTHLY', 'QUARTERLY', 'HALF_YEARLY', 'YEARLY', 'CUSTOM']),
  amount: z.number().positive('Amount must be positive'),
  admission_fee: z.number().min(0).default(0),
  room_type_id: uuidField('Invalid room type ID').nullish(),
  shift_type: z.enum(['FULL_DAY', 'HALF_DAY']).nullish(),
  duration_days: z.number().int().positive().nullish(),
  security_deposit: z.number().min(0).nullish(),
  deposit_refundable: z.boolean().optional(),
  advance_amount: z.number().min(0).nullish(),
  first_installment: z.number().min(0).nullish(),
  status: z.enum(['active', 'inactive']).optional(),
  effective_from: z.string().datetime().optional(),
  effective_to: z.string().datetime().optional(),
});

export const updateFeePlanSchema = createFeePlanSchema.partial();
