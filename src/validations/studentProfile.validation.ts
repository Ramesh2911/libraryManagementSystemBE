import { z } from 'zod';

const emailField = z.string().trim().email('Invalid email address').max(160);
const phoneField = z
  .string()
  .trim()
  .regex(/^(\+91)?[6-9]\d{9}$/, 'Phone must be a valid 10-digit Indian mobile number');
const genderField = z.enum(['male', 'female', 'other', 'MALE', 'FEMALE', 'OTHER'], {
  message: 'gender must be male, female or other',
});

export const updateProfileSchema = z
  .object({
    name: z.string().trim().min(2).max(120).optional(),
    email: emailField.optional(),
    course: z.string().trim().max(120).optional(),
    emergencyContact: phoneField.optional(),
  })
  .refine((d) => Object.values(d).some((v) => v !== undefined), {
    message: 'At least one field is required',
  });

export const preferencesSchema = z
  .object({
    feeRemindersEnabled: z.boolean().optional(),
    attendanceAlertsEnabled: z.boolean().optional(),
    announcementsEnabled: z.boolean().optional(),
  })
  .refine((d) => Object.values(d).some((v) => v !== undefined), {
    message: 'At least one preference is required',
  });

// Multipart text fields (files handled by multer)
export const registerProfileSchema = z.object({
  fullName: z.string().trim().min(2).max(120),
  phone: phoneField,
  whatsappNumber: phoneField,
  email: emailField,
  gender: genderField,
  course: z.string().trim().min(1).max(120),
  emergencyContact: phoneField,
  documentType: z.enum(['collegeId', 'idProof']).optional(),
});
