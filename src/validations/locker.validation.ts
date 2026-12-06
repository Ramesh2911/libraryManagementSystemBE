import { z } from 'zod';
import { uuidField } from './common';

export const createLockerSchema = z.object({
  library_id: uuidField(),
  locker_number: z.string().min(1),
  fee: z.number().min(0).optional()
});

export const assignLockerSchema = z.object({
  student_id: uuidField()
});

export const releaseLockerSchema = z.object({});

export const updateLockerStatusSchema = z.object({
  status: z.enum(['available', 'maintenance'], {
    message: 'status must be available or maintenance',
  }),
  reason: z.string().trim().max(120).optional(),
  notes: z.string().trim().max(500).optional(),
});
