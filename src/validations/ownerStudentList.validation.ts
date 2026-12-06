import { z } from 'zod';

const studentStatusEnum = z.enum([
  'all',
  'active',
  'full_day',
  'half_day',
  'one_day_admission',
  'old_student',
  'left_student',
]);

const paymentStatusEnum = z.enum([
  'all',
  'paid',
  'pending',
  'overdue',
  'overdue_1_7',
  'overdue_8_15',
  'overdue_16_plus',
]);

const sortByEnum = z.enum(['name', 'admission_date', 'created_at', 'seat_number', 'due_date']);

/** GET /owner/students */
export const studentListQuerySchema = z.object({
  studentStatus: studentStatusEnum.default('all'),
  paymentStatus: paymentStatusEnum.default('all'),
  search: z.string().trim().optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  sortBy: sortByEnum.default('created_at'),
  sortOrder: z.enum(['asc', 'desc']).default('desc'),
});

export type StudentListQuery = z.infer<typeof studentListQuerySchema>;

/** GET /owner/students/search-suggestions?q= */
export const searchSuggestionsQuerySchema = z.object({
  q: z.string().trim().min(1, 'q is required'),
  limit: z.coerce.number().int().min(1).max(20).default(10),
});

/** GET /owner/students/export?format= */
export const exportQuerySchema = z.object({
  format: z.enum(['csv', 'xlsx', 'pdf']).default('csv'),
  studentStatus: studentStatusEnum.default('all'),
  paymentStatus: paymentStatusEnum.default('all'),
  search: z.string().trim().optional(),
  sortBy: sortByEnum.default('created_at'),
  sortOrder: z.enum(['asc', 'desc']).default('desc'),
});

export type ExportQuery = z.infer<typeof exportQuerySchema>;

/** GET /owner/students/{studentId}/payments | /history */
export const studentTabQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

/** PATCH /owner/students/{studentId} */
export const updateStudentSchema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters').optional(),
  mobile: z.string().trim().regex(/^\d{10}$/, 'Mobile must be 10 digits').optional(),
  whatsapp: z.string().trim().regex(/^\d{10}$/, 'WhatsApp must be 10 digits').optional(),
  email: z
    .string()
    .trim()
    .email('Invalid email')
    .optional()
    .or(z.literal('').transform(() => undefined)),
  gender: z.enum(['male', 'female', 'other']).optional(),
  collegeName: z.string().trim().max(200).optional(),
  course: z.string().trim().max(120).optional(),
  verificationToken: z.string().trim().min(1).optional(),
  mobileVerificationId: z.string().trim().min(1).optional(),
});

export type UpdateStudentInput = z.infer<typeof updateStudentSchema>;

/** POST /owner/students/{studentId}/seat-transfers */
export const seatTransferSchema = z.object({
  targetSeatId: z.string().trim().min(1, 'targetSeatId is required'),
  effectiveAt: z.string().trim().min(1).optional(),
  reason: z.string().trim().max(500).optional(),
  notes: z.string().trim().max(500).optional(),
});

/** PATCH /owner/students/{studentId}/lifecycle */
export const lifecycleSchema = z.object({
  status: z.enum(['active', 'old_student', 'left_student']),
  effectiveDate: z
    .string()
    .trim()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'effectiveDate must be YYYY-MM-DD')
    .optional(),
  reason: z.string().trim().max(500).optional(),
});
