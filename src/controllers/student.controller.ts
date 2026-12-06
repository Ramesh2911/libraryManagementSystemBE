import { Request, Response } from 'express';
import bcrypt from 'bcryptjs';
import { prisma, getTenantPrisma } from '../config/prisma';
import { verifyOtp } from '../services/otp.service';
import { createStudentSchema, updateStudentSchema } from '../validations/student.validation';
import { selfRegisterSchema } from '../validations/studentRegistration.validation';
import { createInAppNotification } from '../services/inAppNotification.service';
import { getVerification, consumeVerification } from '../services/studentVerification.service';
import { generateTokens, storeSession } from './auth.controller';
import { ok, fail } from '../utils/response';

/**
 * POST /students/register — dual mode:
 *  - Authenticated OWNER/COORDINATOR (Bearer token): legacy create path.
 *  - Anonymous: student self-registration (public signup flow).
 */
export const registerStudent = async (req: Request, res: Response) => {
  const role = req.user?.role;
  if (role === 'OWNER' || role === 'COORDINATOR') {
    return legacyCreateStudent(req, res);
  }
  return selfRegister(req, res);
};

// ---------------------------------------------------------------------------
// Legacy authenticated create (owner/coordinator, existing Flutter flow)
// ---------------------------------------------------------------------------
const legacyCreateStudent = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const validatedData = createStudentSchema.parse(req.body);

    // Phone OTP verified at account creation when provided (legacy callers send otp)
    if (validatedData.otp) {
      const otpCheck = await verifyOtp(validatedData.mobile, validatedData.otp);
      if (!otpCheck.ok) {
        const status = otpCheck.code === 'OTP_EXPIRED' ? 400 : 401;
        return res.status(status).json({ error: otpCheck.message, code: otpCheck.code });
      }
    }

    // Check if mobile already exists for this tenant
    const existingStudent = await prismaTenant.student.findFirst({
      where: { mobile: validatedData.mobile }
    });

    if (existingStudent) {
      return res.status(400).json({ error: 'Student with this mobile already exists' });
    }

    const hashedPassword = await bcrypt.hash(validatedData.password, 10);

    const student = await prismaTenant.student.create({
      data: {
        tenant_id: tenantId,
        name: validatedData.name,
        mobile: validatedData.mobile,
        parent_mobile: validatedData.parent_mobile,
        address: validatedData.address,
        college: validatedData.college,
        emergency_contact: validatedData.emergency_contact,
        password: hashedPassword,
        photo_url: validatedData.photo_url,
        aadhaar_ref: validatedData.aadhaar_ref
      },
      select: {
        student_id: true,
        name: true,
        mobile: true,
        status: true,
        createdAt: true
      }
    });

    await createInAppNotification({
      tenantId,
      recipientRef: tenantId,
      category: 'ADMISSION',
      title: 'New Student Registered',
      message: `${student.name} has been registered successfully.`,
      referenceType: 'student',
      referenceId: student.student_id,
    });

    res.status(201).json({ message: 'Student registered successfully', student });
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return res.status(400).json({ error: 'Validation failed', details: error.issues });
    }
    res.status(500).json({ error: 'Failed to register student' });
  }
};

// ---------------------------------------------------------------------------
// Public self-registration (PART B of Student Registration contract)
// tenantId resolution (PART E #12): body.tenantId wins; else single-tenant
// fallback when exactly one owner/tenant exists; else 400 LIBRARY_REQUIRED.
// ---------------------------------------------------------------------------
const selfRegister = async (req: Request, res: Response) => {
  try {
    const parsed = selfRegisterSchema.safeParse(req.body);
    if (!parsed.success) return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    const data = parsed.data;

    // Verify OTP proof: direct otp OR verified verificationToken
    if (data.otp) {
      const check = await verifyOtp(data.mobile, data.otp);
      if (!check.ok) {
        const status = check.code === 'OTP_EXPIRED' ? 410 : 422;
        return fail(res, check.message, status, check.code);
      }
    } else if (data.verificationToken) {
      const record = await getVerification(data.verificationToken);
      if (!record) return fail(res, 'Verification not found or expired', 410, 'VERIFICATION_EXPIRED');
      if (!record.verified) return fail(res, 'Mobile number not verified', 422, 'MOBILE_NOT_VERIFIED');
      if (record.phone !== data.mobile) {
        return fail(res, 'Verification does not match the submitted mobile', 422, 'VERIFICATION_MISMATCH');
      }
    }

    // Resolve tenant (library) for the new student
    let tenantId = data.tenantId;
    if (!tenantId) {
      const owners = await prisma.owner.findMany({ select: { tenant_id: true }, take: 2 });
      if (owners.length === 1) tenantId = owners[0].tenant_id;
      else if (owners.length === 0) return fail(res, 'No library available for registration', 400, 'LIBRARY_REQUIRED');
      else return fail(res, 'tenantId is required to choose a library', 400, 'LIBRARY_REQUIRED');
    } else {
      const owner = await prisma.owner.findUnique({ where: { tenant_id: tenantId } });
      if (!owner) return fail(res, 'Library not found', 404, 'LIBRARY_NOT_FOUND');
    }

    const prismaTenant = getTenantPrisma(tenantId);

    const existing = await prismaTenant.student.findFirst({ where: { mobile: data.mobile } });
    if (existing) return fail(res, 'This mobile number is already registered', 409, 'DUPLICATE_MOBILE');

    const hashedPassword = await bcrypt.hash(data.password, 10);
    const whatsappNumber = data.whatsappSameAsMobile ? data.mobile : data.whatsappNumber ?? data.mobile;

    const student = await prismaTenant.student.create({
      data: {
        tenant_id: tenantId,
        name: data.name,
        mobile: data.mobile,
        whatsapp_number: whatsappNumber,
        gender: data.gender,
        address: data.address,
        ...(data.email ? { email: data.email } : {}),
        password: hashedPassword,
        password_setup_required: false,
      },
      select: {
        student_id: true,
        name: true,
        mobile: true,
        whatsapp_number: true,
        email: true,
        gender: true,
        address: true,
        status: true,
      },
    });

    if (data.verificationToken) await consumeVerification(data.verificationToken);

    const tokens = generateTokens({ sub: student.student_id, tenant_id: tenantId, role: 'STUDENT' }, false);
    await storeSession(student.student_id, tokens.refreshToken, req.body?.device || 'Unknown Device', req.ip || 'Unknown IP');

    return res.status(201).json({
      success: true,
      statusCode: 201,
      message: 'Student registration successful.',
      data: {
        student: {
          id: student.student_id,
          name: student.name,
          mobile: student.mobile,
          whatsappNumber: student.whatsapp_number,
          email: student.email,
          gender: student.gender,
          address: student.address,
          status: student.status.toUpperCase(),
        },
        tokens,
      },
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    console.error('[student] selfRegister', error);
    return fail(res, 'Failed to register student', 500);
  }
};

export const getStudents = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const status = req.query.status as string | undefined;
    const search = req.query.search as string | undefined;

    const whereClause: any = {};
    if (status) {
      whereClause.status = status;
    }
    if (search) {
      whereClause.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { mobile: { contains: search } }
      ];
    }

    const students = await prismaTenant.student.findMany({
      where: whereClause,
      select: {
        student_id: true,
        name: true,
        mobile: true,
        college: true,
        status: true,
        createdAt: true,
        seatAssignments: {
          where: { status: 'ACTIVE' },
          select: { seat_id: true, seat: { select: { seat_number: true, room_id: true } } }
        }
      },
      orderBy: { createdAt: 'desc' }
    });

    res.json(students);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch students' });
  }
};

export const updateStudent = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const studentId = req.params.id as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const validatedData = updateStudentSchema.parse(req.body);

    const student = await prismaTenant.student.update({
      where: { student_id: studentId },
      data: validatedData,
      select: {
        student_id: true,
        name: true,
        mobile: true,
        status: true
      }
    });

    res.json({ message: 'Student updated successfully', student });
  } catch (error: any) {
    if (error.code === 'P2025') {
      return res.status(404).json({ error: 'Student not found' });
    }
    if (error.name === 'ZodError') {
      return res.status(400).json({ error: 'Validation failed', details: error.issues });
    }
    res.status(500).json({ error: 'Failed to update student' });
  }
};

export const deleteStudent = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const studentId = req.params.id as string;
    const prismaTenant = getTenantPrisma(tenantId);

    // Ensure student does not have an active seat
    const student = await prismaTenant.student.findUnique({
      where: { student_id: studentId },
      include: { seatAssignments: { where: { status: 'ACTIVE' } } }
    });

    if (!student) {
      return res.status(404).json({ error: 'Student not found' });
    }

    if (student.seatAssignments.length > 0) {
      return res.status(400).json({ error: 'Cannot delete student holding an active seat. Vacate the seat first.' });
    }

    const updatedStudent = await prismaTenant.student.update({
      where: { student_id: studentId },
      data: { status: 'cancelled' },
      select: { student_id: true, name: true, status: true }
    });

    res.json({ message: 'Student deleted (cancelled) successfully', student: updatedStudent });
  } catch (error: any) {
    if (error.message) {
      return res.status(400).json({ error: error.message });
    }
    res.status(500).json({ error: 'Failed to delete student' });
  }
};
