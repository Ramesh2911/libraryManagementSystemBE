import { z } from 'zod';

/** POST /owner/admissions/{admissionId}/payments */
export const createPaymentIntentSchema = z.object({
  method: z.enum(['cash', 'upi', 'card', 'net_banking', 'other']),
  amount: z.number().positive('amount must be positive'),
  notes: z.string().trim().max(500).optional(),
});

/** POST /owner/payments/{paymentId}/confirm */
export const confirmPaymentSchema = z.object({
  method: z.enum(['cash', 'upi', 'card', 'net_banking', 'other']).optional(),
  receivedAmount: z.number().positive('receivedAmount must be positive'),
  transactionReference: z.string().trim().max(120).nullable().optional(),
  receivedAt: z.string().trim().min(1).optional(),
  notes: z.string().trim().max(500).optional(),
});
