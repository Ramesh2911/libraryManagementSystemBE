import { z } from 'zod';

const phoneField = z.string().trim().regex(/^\d{10}$/, 'Mobile must be 10 digits');
const genderField = z.enum(['MALE', 'FEMALE', 'OTHER'], { message: 'gender must be MALE, FEMALE or OTHER' });
const emailField = z.string().trim().email('Invalid email').optional().or(z.literal('').transform(() => undefined));
const otpField = z.string().trim().regex(/^\d{6}$/, 'OTP must be 6 digits');

/** POST /owner/students/mobile-verifications  { phone } */
export const sendStudentOtpSchema = z.object({
  phone: phoneField,
});

/** POST /owner/students/mobile-verifications/verify  { phone, otp } */
export const verifyStudentOtpSchema = z.object({
  phone: phoneField,
  otp: otpField,
});

/** POST /owner/students/mobile-verifications/{verificationId}/verify  { otp } */
export const verifyStudentOtpByIdSchema = z.object({
  otp: otpField,
});

/**
 * POST /owner/students — Owner/Coordinator creates student.
 * Verification proof: verificationToken OR mobileVerificationId (both from verify step).
 * Missing proof is rejected in the controller with 422 MOBILE_NOT_VERIFIED.
 */
export const ownerCreateStudentSchema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters'),
  phone: phoneField,
  whatsappNumber: phoneField.optional(),
  whatsappSameAsMobile: z.boolean().optional(),
  email: emailField,
  gender: genderField,
  address: z.string().trim().min(1, 'Address is required'),
  studentIdProofUrl: z.string().trim().url('Must be a valid URL').optional(),
  mobileVerificationId: z.string().trim().min(1).optional(),
  verificationToken: z.string().trim().min(1).optional(),
});

/** POST /students/register — Student self-registration (public) */
export const selfRegisterSchema = z
  .object({
    name: z.string().trim().min(2, 'Name must be at least 2 characters'),
    mobile: phoneField,
    whatsappNumber: phoneField.optional(),
    whatsappSameAsMobile: z.boolean().optional(),
    email: emailField,
    gender: genderField,
    address: z.string().trim().min(1, 'Address is required'),
    password: z
      .string()
      .min(8, 'Password must be at least 8 characters')
      .regex(/[A-Za-z]/, 'Password must contain a letter')
      .regex(/[0-9]/, 'Password must contain a digit'),
    otp: otpField.optional(),
    verificationId: z.string().trim().min(1).optional(),
    verificationToken: z.string().trim().min(1).optional(),
    // Self-registration must know which tenant/library to join (backend decision PART E #12)
    tenantId: z.string().trim().min(1).optional(),
  })
  .refine((d) => d.otp || d.verificationToken, {
    message: 'OTP or verificationToken is required',
    path: ['otp'],
  });

/** POST /owner/students/{studentId}/password-setup-link */
export const passwordSetupLinkSchema = z.object({
  preferredChannel: z.enum(['AUTO', 'WHATSAPP', 'SMS', 'EMAIL']).optional().default('AUTO'),
});

/** POST /auth/password/setup — public, token-based */
export const passwordSetupSchema = z
  .object({
    token: z.string().trim().min(16, 'Invalid token'),
    password: z
      .string()
      .min(8, 'Password must be at least 8 characters')
      .regex(/[A-Za-z]/, 'Password must contain a letter')
      .regex(/[0-9]/, 'Password must contain a digit'),
    confirmPassword: z.string().optional(),
  })
  .refine((d) => !d.confirmPassword || d.confirmPassword === d.password, {
    message: 'confirmPassword does not match password',
    path: ['confirmPassword'],
  });

/** POST /auth/verify-otp — public { phone, otp } */
export const verifyPublicOtpSchema = z.object({
  phone: phoneField,
  otp: otpField,
  purpose: z.enum(['student_self_register']).optional(),
});
