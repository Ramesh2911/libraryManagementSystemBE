import { Request, Response } from 'express';
import path from 'path';
import fs from 'fs';
import crypto from 'crypto';
import multer from 'multer';
import { getTenantPrisma } from '../config/prisma';
import { ok, fail } from '../utils/response';
import {
  updateProfileSchema,
  preferencesSchema,
  registerProfileSchema,
} from '../validations/studentProfile.validation';

function studentCodeOf(studentId: string): string {
  return `STU-${studentId.replace(/-/g, '').slice(0, 8).toUpperCase()}`;
}

/** 10-digit local mobile -> E.164 +91... */
function e164(mobile: string): string {
  if (!mobile) return mobile;
  if (mobile.startsWith('+')) return mobile;
  if (mobile.length === 10) return `+91${mobile}`;
  return mobile;
}

/** Doc display format: "+91 98765 43210" */
function prettyPhone(mobile: string): string {
  const full = e164(mobile);
  if (!full.startsWith('+91') || full.length !== 13) return full;
  return `+91 ${full.slice(3, 8)} ${full.slice(8)}`;
}

/** Normalize any phone-ish input to 10 digits for comparison. */
function digits10(phone: string): string {
  const d = String(phone).replace(/\D/g, '');
  return d.length === 11 && d.startsWith('91') ? d.slice(1) : d.slice(-10);
}

function dateOnly(d: Date): string {
  const t = new Date(d.getTime() + 5.5 * 3600 * 1000);
  const m = String(t.getUTCMonth() + 1).padStart(2, '0');
  const day = String(t.getUTCDate()).padStart(2, '0');
  return `${t.getUTCFullYear()}-${m}-${day}`;
}

function ordinalSuffix(n: number): string {
  if (n % 100 >= 11 && n % 100 <= 13) return 'th';
  return n % 10 === 1 ? 'st' : n % 10 === 2 ? 'nd' : n % 10 === 3 ? 'rd' : 'th';
}

function membershipStatusOf(status: string): string {
  const map: Record<string, string> = {
    ACTIVE: 'Active',
    PENDING_PAYMENT: 'Pending Payment',
    CANCELLED: 'Cancelled',
    LEFT: 'Left',
  };
  if (map[status]) return map[status];
  return status.charAt(0) + status.slice(1).toLowerCase();
}

function absoluteUrl(req: Request, pathname: string): string {
  const base = process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;
  return `${base.replace(/\/$/, '')}${pathname}`;
}

async function loadStudent(req: Request, res: Response) {
  const studentId = req.user?.sub as string | undefined;
  const tenantId = (req.user?.tenant_id ?? req.tenantId) as string | undefined;
  if (!studentId || !tenantId) {
    fail(res, 'Access token missing', 401, 'UNAUTHORIZED');
    return null;
  }
  const prismaTenant = getTenantPrisma(tenantId);
  const student = await prismaTenant.student.findUnique({ where: { student_id: studentId } });
  if (!student) {
    fail(res, 'Student not found', 404, 'STUDENT_NOT_FOUND');
    return null;
  }
  return { prismaTenant, student, tenantId };
}

// ---------------------------------------------------------------------------
// GET /student/profile
// ---------------------------------------------------------------------------
export const getStudentProfile = async (req: Request, res: Response) => {
  try {
    const loaded = await loadStudent(req, res);
    if (!loaded) return;
    const { prismaTenant, student } = loaded;

    const activeAssignment = await prismaTenant.seatAssignment.findFirst({
      where: { student_id: student.student_id, status: 'ACTIVE' },
      include: {
        seat: { include: { room: { include: { floor: true } } } },
      },
      orderBy: { createdAt: 'desc' },
    });
    const activeAdmission = await prismaTenant.admission.findFirst({
      where: { student_id: student.student_id, status: 'ACTIVE' },
      include: { feePlan: true },
      orderBy: { start_date: 'desc' },
    });

    const seat = activeAssignment?.seat ?? null;
    const room = seat?.room ?? null;
    const floorName = room?.floor?.name ?? '';
    const floorNumberMatch = floorName.replace(/\D/g, '');
    const seatNumber = seat
      ? floorNumberMatch
        ? `${seat.seat_number} (${Number(floorNumberMatch)}${ordinalSuffix(Number(floorNumberMatch))} Floor)`
        : seat.seat_number
      : null;

    return ok(
      res,
      {
        studentId: studentCodeOf(student.student_id),
        name: student.name,
        mobile: prettyPhone(student.mobile),
        email: student.email ?? null,
        course: student.course ?? null,
        emergencyContact: student.emergency_contact ? prettyPhone(student.emergency_contact) : null,
        roomName: room?.name ?? null,
        seatNumber,
        planName: activeAdmission?.feePlan?.name ?? null,
        membershipStatus: activeAdmission ? membershipStatusOf(activeAdmission.status) : 'None',
        validTill: activeAdmission ? dateOnly(new Date(activeAdmission.end_date)) : null,
      },
      'Profile retrieved successfully.'
    );
  } catch (error) {
    console.error('[studentProfile] getStudentProfile', error);
    return fail(res, 'Failed to retrieve profile', 500);
  }
};

// ---------------------------------------------------------------------------
// PUT /student/profile
// ---------------------------------------------------------------------------
export const updateStudentProfile = async (req: Request, res: Response) => {
  try {
    const parsed = updateProfileSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const loaded = await loadStudent(req, res);
    if (!loaded) return;
    const { prismaTenant, student } = loaded;
    const input = parsed.data;

    const updates: Record<string, unknown> = {};
    if (input.name !== undefined) updates.name = input.name;
    if (input.email !== undefined) updates.email = input.email;
    if (input.course !== undefined) updates.course = input.course;
    if (input.emergencyContact !== undefined) updates.emergency_contact = e164(input.emergencyContact);

    const updated = await prismaTenant.student.update({
      where: { student_id: student.student_id },
      data: updates,
      select: {
        student_id: true,
        name: true,
        email: true,
        course: true,
        emergency_contact: true,
      },
    });

    return ok(
      res,
      {
        studentId: studentCodeOf(updated.student_id),
        name: updated.name,
        email: updated.email,
        course: updated.course,
        emergencyContact: updated.emergency_contact ? prettyPhone(updated.emergency_contact) : null,
      },
      'Profile updated successfully.'
    );
  } catch (error) {
    console.error('[studentProfile] updateStudentProfile', error);
    return fail(res, 'Failed to update profile', 500);
  }
};

// ---------------------------------------------------------------------------
// PATCH /student/preferences
// ---------------------------------------------------------------------------
export const updateStudentPreferences = async (req: Request, res: Response) => {
  try {
    const parsed = preferencesSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const loaded = await loadStudent(req, res);
    if (!loaded) return;
    const { prismaTenant, student } = loaded;
    const input = parsed.data;

    const updates: Record<string, unknown> = {};
    if (input.feeRemindersEnabled !== undefined) updates.fee_reminders_enabled = input.feeRemindersEnabled;
    if (input.attendanceAlertsEnabled !== undefined) updates.attendance_alerts_enabled = input.attendanceAlertsEnabled;
    if (input.announcementsEnabled !== undefined) updates.announcements_enabled = input.announcementsEnabled;

    await prismaTenant.student.update({
      where: { student_id: student.student_id },
      data: updates,
      select: { student_id: true },
    });

    return ok(res, null, 'Preferences saved.');
  } catch (error) {
    console.error('[studentProfile] updateStudentPreferences', error);
    return fail(res, 'Failed to save preferences', 500);
  }
};

// ---------------------------------------------------------------------------
// POST /student/register-profile (multipart: text fields + optional files)
// ---------------------------------------------------------------------------
const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const upload = multer({
  storage: multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, UPLOAD_DIR),
    filename: (_req, file, cb) => {
      const ext = path.extname(file.originalname).toLowerCase();
      const prefix = file.fieldname === 'profilePhoto' ? 'avatar' : 'doc';
      cb(null, `${prefix}_${Date.now()}_${crypto.randomBytes(4).toString('hex')}${ext}`);
    },
  }),
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const okMime = /^(image\/(png|jpe?g|webp)|application\/pdf)$/.test(file.mimetype);
    if (!okMime) return cb(new Error('Only PNG/JPG/WEBP images or PDF are allowed'));
    cb(null, true);
  },
});

const uploadProfileFiles = upload.fields([
  { name: 'profilePhoto', maxCount: 1 },
  { name: 'documentFile', maxCount: 1 },
]);

export const registerStudentProfileHandler = (req: Request, res: Response) => {
  uploadProfileFiles(req, res, async (err: any) => {
    if (err) return fail(res, err.message || 'Upload failed', 400, 'UPLOAD_FAILED');
    try {
      const parsed = registerProfileSchema.safeParse(req.body ?? {});
      if (!parsed.success) {
        return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
      }
      const loaded = await loadStudent(req, res);
      if (!loaded) return;
      const { prismaTenant, student } = loaded;
      const data = parsed.data;

      // Phone is auto-bound from the verified OTP session
      if (digits10(data.phone) !== digits10(student.mobile)) {
        return fail(res, 'phone must match the verified mobile number', 422, 'MOBILE_MISMATCH');
      }

      const files = (req.files as Record<string, Express.Multer.File[]>) || {};
      const photo = files.profilePhoto?.[0];
      const document = files.documentFile?.[0];

      if (photo && photo.size > 5 * 1024 * 1024) {
        return fail(res, 'profilePhoto must be 5MB or smaller', 400, 'UPLOAD_FAILED');
      }
      if (document && !data.documentType) {
        return fail(res, 'documentType is required when documentFile is provided', 400, 'VALIDATION_FAILED');
      }

      const updates: Record<string, unknown> = {
        name: data.fullName,
        whatsapp_number: e164(data.whatsappNumber),
        email: data.email,
        gender: data.gender.toUpperCase(),
        course: data.course,
        emergency_contact: e164(data.emergencyContact),
      };
      if (photo) updates.photo_url = `/uploads/${photo.filename}`;
      if (document) updates.student_id_proof_url = `/uploads/${document.filename}`;

      const updated = await prismaTenant.student.update({
        where: { student_id: student.student_id },
        data: updates,
        select: {
          student_id: true,
          name: true,
          mobile: true,
          whatsapp_number: true,
          email: true,
          gender: true,
          course: true,
          emergency_contact: true,
          photo_url: true,
          student_id_proof_url: true,
        },
      });

      return res.status(201).json({
        success: true,
        statusCode: 201,
        message: 'Student profile registered successfully.',
        data: {
          studentId: studentCodeOf(updated.student_id),
          fullName: updated.name,
          phone: e164(updated.mobile),
          whatsappNumber: updated.whatsapp_number ? e164(updated.whatsapp_number) : null,
          email: updated.email,
          gender: updated.gender ? updated.gender.toLowerCase() : null,
          course: updated.course,
          emergencyContact: updated.emergency_contact ? e164(updated.emergency_contact) : null,
          profilePhotoUrl: updated.photo_url ? absoluteUrl(req, updated.photo_url) : null,
          document: document
            ? {
                type: data.documentType,
                documentUrl: absoluteUrl(req, `/uploads/${document.filename}`),
                fileName: document.originalname,
              }
            : null,
        },
        timestamp: new Date().toISOString(),
      });
    } catch (error) {
      console.error('[studentProfile] registerStudentProfile', error);
      return fail(res, 'Failed to register student profile', 500);
    }
  });
};
