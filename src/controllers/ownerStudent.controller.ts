import { Request, Response } from 'express';
import path from 'path';
import fs from 'fs';
import crypto from 'crypto';
import bcrypt from 'bcryptjs';
import multer from 'multer';
import { getTenantPrisma, prisma } from '../config/prisma';
import { sendOtp, verifyOtp } from '../services/otp.service';
import {
  createVerification,
  getVerification,
  getVerificationTokenById,
  getVerificationTokenByPhone,
  markVerified,
  consumeVerification,
  issuePasswordSetupToken,
} from '../services/studentVerification.service';
import {
  sendStudentOtpSchema,
  verifyStudentOtpSchema,
  verifyStudentOtpByIdSchema,
  ownerCreateStudentSchema,
  passwordSetupLinkSchema,
} from '../validations/studentRegistration.validation';
import { ok, fail } from '../utils/response';

// ---------------------------------------------------------------------------
// Delivery channels: none configured in this deployment (no SMS/WhatsApp/SMTP
// provider). Values reported honestly per contract; dev gets a setup URL so
// the flow is testable end-to-end (same pattern as devOtp).
// ---------------------------------------------------------------------------
const CONFIGURED_CHANNEL = 'NONE';

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const upload = multer({
  storage: multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, UPLOAD_DIR),
    filename: (_req, file, cb) => {
      const ext = path.extname(file.originalname).toLowerCase();
      cb(null, `idproof_${Date.now()}_${crypto.randomBytes(4).toString('hex')}${ext}`);
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const okMime = /^(image\/(png|jpe?g|webp)|application\/pdf)$/.test(file.mimetype);
    if (!okMime) return cb(new Error('Only PNG/JPG/WEBP images or PDF are allowed'));
    cb(null, true);
  },
});
export const uploadStudentIdProof = upload.single('file');

function absoluteUrl(req: Request, pathname: string): string {
  const base = process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;
  return `${base}${pathname}`;
}

async function buildPasswordSetupDelivery(req: Request, studentId: string, tenantId: string) {
  const token = await issuePasswordSetupToken(studentId, tenantId);
  // Expose the setup URL when it can actually be delivered to a human:
  // - non-production (dev convenience), or
  // - no SMS/WhatsApp channel configured (NONE) — otherwise the link is never
  //   delivered anywhere and the owner has no way to hand it to the student.
  const exposeUrl = process.env.NODE_ENV !== 'production' || CONFIGURED_CHANNEL === 'NONE';
  const devSetupUrl = exposeUrl
    ? absoluteUrl(req, `/api/v1/auth/password/setup?token=${token}`)
    : undefined;
  return {
    deliveryStatus: CONFIGURED_CHANNEL === 'NONE' ? 'PENDING' : 'REQUESTED',
    deliveryChannel: CONFIGURED_CHANNEL,
    ...(devSetupUrl ? { devSetupUrl } : {}),
  };
}

function mapStudentToDoc(s: any, statusOverride?: string) {
  return {
    id: s.student_id,
    name: s.name,
    phone: s.mobile,
    whatsappNumber: s.whatsapp_number ?? s.mobile,
    email: s.email ?? null,
    gender: s.gender ?? null,
    address: s.address ?? null,
    studentIdProofUrl: s.student_id_proof_url ?? null,
    status: statusOverride ?? (s.password_setup_required ? 'PENDING_PASSWORD_SETUP' : 'ACTIVE'),
  };
}

// ---------------------------------------------------------------------------
// 1) POST /owner/students/mobile-verifications — send OTP
// ---------------------------------------------------------------------------
export const sendStudentMobileOtp = async (req: Request, res: Response) => {
  try {
    const parsed = sendStudentOtpSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const { phone } = parsed.data;

    const sent = await sendOtp(phone);
    if (!sent.ok) {
      const status = sent.code === 'RESEND_COOLDOWN' || sent.code === 'RATE_LIMITED' ? 429 : 400;
      return fail(res, sent.message, status, sent.code);
    }

    const { verificationId } = await createVerification(phone, 'owner_student_create', req.tenantId);
    return ok(
      res,
      {
        verificationId,
        phone,
        expiresIn: 300,
        resendAfter: 30,
        ...(process.env.NODE_ENV !== 'production' ? { devOtp: (sent as any).devOtp ?? null } : {}),
      },
      'OTP sent successfully.'
    );
  } catch (err) {
    console.error('[ownerStudent] sendStudentMobileOtp', err);
    return fail(res, 'Failed to send OTP', 500);
  }
};

// ---------------------------------------------------------------------------
// 2) POST /owner/students/mobile-verifications/verify — { phone, otp }
// 3) POST /owner/students/mobile-verifications/{verificationId}/verify — { otp }
// ---------------------------------------------------------------------------
async function completeVerification(req: Request, res: Response, phone: string, otp: string) {
  const check = await verifyOtp(phone, otp);
  if (!check.ok) {
    const status = check.code === 'OTP_EXPIRED' ? 410 : 422;
    return fail(res, check.message, status, check.code);
  }

  let token = await getVerificationTokenByPhone(phone);
  let record;
  if (token) {
    record = await markVerified(token);
  } else {
    const created = await createVerification(phone, 'owner_student_create', req.tenantId);
    token = created.verificationToken;
    record = await markVerified(token);
  }
  if (!record) return fail(res, 'Verification not found or expired', 404, 'VERIFICATION_NOT_FOUND');

  return ok(
    res,
    {
      verificationId: record.verificationId,
      phone: record.phone,
      verified: true,
      verificationToken: token,
    },
    'Mobile number verified successfully.'
  );
}

export const verifyStudentMobileOtp = async (req: Request, res: Response) => {
  try {
    const parsed = verifyStudentOtpSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    return await completeVerification(req, res, parsed.data.phone, parsed.data.otp);
  } catch (err) {
    console.error('[ownerStudent] verifyStudentMobileOtp', err);
    return fail(res, 'Failed to verify OTP', 500);
  }
};

export const verifyStudentMobileOtpById = async (req: Request, res: Response) => {
  try {
    const parsed = verifyStudentOtpByIdSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const verificationId = req.params.verificationId as string;
    const token = await getVerificationTokenById(verificationId);
    if (!token) return fail(res, 'Verification not found or expired', 404, 'VERIFICATION_NOT_FOUND');
    const record = await getVerification(token);
    if (!record) return fail(res, 'Verification not found or expired', 404, 'VERIFICATION_NOT_FOUND');
    return await completeVerification(req, res, record.phone, parsed.data.otp);
  } catch (err) {
    console.error('[ownerStudent] verifyStudentMobileOtpById', err);
    return fail(res, 'Failed to verify OTP', 500);
  }
};

// ---------------------------------------------------------------------------
// 4) POST /owner/students/uploads — multipart student ID proof
// ---------------------------------------------------------------------------
export const uploadStudentIdProofHandler = (req: Request, res: Response) => {
  uploadStudentIdProof(req, res, (err: any) => {
    if (err) return fail(res, err.message || 'Upload failed', 400, 'UPLOAD_FAILED');
    if (!req.file) return fail(res, 'file is required', 400, 'VALIDATION_FAILED');
    const kind = (req.body.kind as string) || 'student_id_proof';
    const filename = req.file.filename;
    return ok(
      res,
      {
        fileUrl: absoluteUrl(req, `/uploads/${filename}`),
        fileId: filename,
        kind,
      },
      'File uploaded successfully.'
    );
  });
};

// ---------------------------------------------------------------------------
// 5) POST /owner/students — create student (verified mobile required)
// ---------------------------------------------------------------------------
export const createOwnerStudent = async (req: Request, res: Response) => {
  try {
    const parsed = ownerCreateStudentSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const data = parsed.data;
    const tenantId = req.tenantId as string;

    // Resolve + validate verification proof
    let verificationToken = data.verificationToken;
    if (!verificationToken && data.mobileVerificationId) {
      verificationToken =
        (await getVerificationTokenById(data.mobileVerificationId)) ?? undefined;
    }
    if (!verificationToken) {
      return fail(res, 'Mobile verification is required', 422, 'MOBILE_NOT_VERIFIED');
    }
    const record = await getVerification(verificationToken);
    if (!record) return fail(res, 'Mobile verification not found or expired', 410, 'VERIFICATION_EXPIRED');
    if (!record.verified) return fail(res, 'Mobile number not verified', 422, 'MOBILE_NOT_VERIFIED');
    if (record.phone !== data.phone) {
      return fail(res, 'Verification does not match the submitted phone', 422, 'VERIFICATION_MISMATCH');
    }
    if (record.tenantId && record.tenantId !== tenantId) {
      return fail(res, 'Verification not valid for this tenant', 403, 'VERIFICATION_SCOPE');
    }

    const prismaTenant = getTenantPrisma(tenantId);

    const existing = await prismaTenant.student.findFirst({ where: { mobile: data.phone } });
    if (existing) {
      return fail(res, 'Student with this mobile already exists', 409, 'DUPLICATE_MOBILE');
    }

    const whatsappNumber = data.whatsappSameAsMobile ? data.phone : data.whatsappNumber ?? data.phone;
    const tempPassword = await bcrypt.hash(crypto.randomBytes(24).toString('hex'), 10);

    const student = await prismaTenant.student.create({
      data: {
        tenant_id: tenantId,
        name: data.name,
        mobile: data.phone,
        whatsapp_number: whatsappNumber,
        gender: data.gender,
        address: data.address,
        ...(data.email ? { email: data.email } : {}),
        ...(data.studentIdProofUrl ? { student_id_proof_url: data.studentIdProofUrl } : {}),
        password: tempPassword,
        password_setup_required: true,
      },
    });

    await consumeVerification(verificationToken);

    const passwordSetup = await buildPasswordSetupDelivery(req, student.student_id, tenantId);

    return res.status(201).json({
      success: true,
      statusCode: 201,
      message: 'Student created successfully. Password setup link has been requested.',
      data: {
        student: mapStudentToDoc(student),
        passwordSetup,
      },
      timestamp: new Date().toISOString(),
    });
  } catch (err) {
    console.error('[ownerStudent] createOwnerStudent', err);
    return fail(res, 'Failed to create student', 500);
  }
};

// ---------------------------------------------------------------------------
// 6) POST /owner/students/{studentId}/password-setup-link — send/resend
// ---------------------------------------------------------------------------
export const sendPasswordSetupLink = async (req: Request, res: Response) => {
  try {
    const parsed = passwordSetupLinkSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const studentId = req.params.studentId as string;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const student = await prismaTenant.student.findUnique({ where: { student_id: studentId } });
    if (!student) return fail(res, 'Student not found', 404, 'STUDENT_NOT_FOUND');

    const delivery = await buildPasswordSetupDelivery(req, studentId, tenantId);
    return ok(
      res,
      { studentId, deliveryStatus: delivery.deliveryStatus, deliveryChannel: delivery.deliveryChannel, ...(delivery.devSetupUrl ? { devSetupUrl: delivery.devSetupUrl } : {}) },
      'Password setup link delivery has been requested.'
    );
  } catch (err) {
    console.error('[ownerStudent] sendPasswordSetupLink', err);
    return fail(res, 'Failed to request password setup link', 500);
  }
};

// Used by auth controller password setup — exported for reuse
export async function setStudentPassword(studentId: string, tenantId: string, newPassword: string) {
  const prismaTenant = getTenantPrisma(tenantId);
  const hashed = await bcrypt.hash(newPassword, 10);
  return prismaTenant.student.update({
    where: { student_id: studentId },
    data: { password: hashed, password_setup_required: false },
  });
}

export { mapStudentToDoc };
