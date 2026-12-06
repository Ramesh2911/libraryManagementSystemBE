import { Request, Response } from 'express';
import ExcelJS from 'exceljs';
import { prisma, getTenantPrisma } from '../config/prisma';
import { ok, fail } from '../utils/response';
import {
  getVerification,
  getVerificationTokenById,
  consumeVerification,
} from '../services/studentVerification.service';
import { mapStudentToDoc } from './ownerStudent.controller';
import { buildReportPdf } from '../utils/pdfTable';
import {
  studentListQuerySchema,
  searchSuggestionsQuerySchema,
  exportQuerySchema,
  studentTabQuerySchema,
  updateStudentSchema,
  seatTransferSchema,
  lifecycleSchema,
  type StudentListQuery,
  type ExportQuery,
  type UpdateStudentInput,
} from '../validations/ownerStudentList.validation';

const OVERDUE_BALANCE_STATUSES = ['DUE', 'PARTIALLY_PAID', 'OVERDUE', 'UPCOMING'] as const;
const DAY_MS = 86400000;

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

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

function initialsOf(name: string): string {
  return name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0]!.toUpperCase())
    .join('');
}

/** Lifecycle: legacy `cancelled` maps to doc's left_student. */
function lifecycleOf(status: string): 'active' | 'old_student' | 'left_student' {
  if (status === 'active') return 'active';
  if (status === 'old_student') return 'old_student';
  return 'left_student'; // cancelled | left_student
}

function shiftOf(slot: { name?: string | null } | null | undefined): 'full_day' | 'half_day' {
  if (slot?.name && /half/i.test(slot.name)) return 'half_day';
  return 'full_day';
}

function floorNumberOf(floor: { name?: string | null } | null | undefined): number | string | null {
  if (!floor?.name) return null;
  const digits = floor.name.replace(/\D/g, '');
  return digits ? Number(digits) : floor.name;
}

function roomTypeOf(room: {
  type?: string | null;
  roomType?: { name?: string | null } | null;
} | null | undefined): string | null {
  if (!room) return null;
  const name = room.roomType?.name ?? room.type;
  if (!name) return null;
  return name.toLowerCase().replace(/\s+/g, '_');
}

/** Calendar days overdue as of IST "today". */
function overdueDaysOf(dueDate: Date, now: Date): number {
  const istDayStart = (d: Date) => {
    const t = new Date(d.getTime() + 5.5 * 3600 * 1000);
    return Date.UTC(t.getUTCFullYear(), t.getUTCMonth(), t.getUTCDate());
  };
  const diff = istDayStart(now) - istDayStart(dueDate);
  return Math.max(0, Math.floor(diff / DAY_MS));
}

function istDateKey(d: Date): string {
  const t = new Date(d.getTime() + 5.5 * 3600 * 1000);
  const m = String(t.getUTCMonth() + 1).padStart(2, '0');
  const day = String(t.getUTCDate()).padStart(2, '0');
  return `${t.getUTCFullYear()}-${m}-${day}`;
}

type PaymentSummary = {
  status: 'paid' | 'pending' | 'overdue';
  amountDue: number;
  dueDate: string | null;
  overdueDays: number;
};

/** Derive payment status for a student from fee obligations. */
function paymentSummaryFor(
  obligations: Array<{ due_date: Date; amount_due: number; amount_paid: number; status: string }>,
  now: Date
): PaymentSummary {
  const open = obligations.filter(
    (o) =>
      o.status !== 'PAID' &&
      o.status !== 'WAIVED' &&
      o.status !== 'CANCELLED' &&
      o.amount_due - o.amount_paid > 0.009
  );
  if (open.length === 0) {
    return { status: 'paid', amountDue: 0, dueDate: null, overdueDays: 0 };
  }
  const sorted = [...open].sort((a, b) => a.due_date.getTime() - b.due_date.getTime());
  const oldest = sorted[0]!;
  const amountDue = open.reduce((s, o) => s + (o.amount_due - o.amount_paid), 0);
  const days = overdueDaysOf(oldest.due_date, now);
  if (days > 0) {
    return { status: 'overdue', amountDue, dueDate: dateOnly(oldest.due_date), overdueDays: days };
  }
  return { status: 'pending', amountDue, dueDate: dateOnly(oldest.due_date), overdueDays: 0 };
}

function dateOnly(d: Date): string {
  return istDateKey(d);
}

function isoOrNull(d: Date | null | undefined): string | null {
  return d ? d.toISOString() : null;
}

type EnrichedStudent = {
  student: any;
  assignment: any;
  admission: any;
  payment: PaymentSummary;
  lifecycle: 'active' | 'old_student' | 'left_student';
  shift: 'full_day' | 'half_day';
  oneDayAdmission: boolean;
};

/** Load every student of the tenant with seat/admission/fee relations in one query. */
async function collectStudents(prismaTenant: any, now: Date): Promise<EnrichedStudent[]> {
  const students = await prismaTenant.student.findMany({
    include: {
      seatAssignments: {
        where: { status: 'ACTIVE' },
        orderBy: { start_at: 'desc' },
        include: {
          seat: { include: { room: { include: { floor: true, roomType: true } } } },
          timeSlot: true,
        },
      },
      admissions: {
        where: { status: 'ACTIVE' },
        orderBy: { start_date: 'desc' },
        include: { feePlan: true },
      },
      feeObligations: { where: { status: { in: [...OVERDUE_BALANCE_STATUSES] } } },
    },
    orderBy: { createdAt: 'desc' },
  });

  const todayKey = istDateKey(now);

  return students.map((s: any) => {
    const assignment = s.seatAssignments[0] ?? null;
    const admission = s.admissions[0] ?? null;
    const lifecycle = lifecycleOf(s.status);
    const shift = shiftOf(assignment?.timeSlot);
    const oneDayAdmission =
      lifecycle === 'active' &&
      !!admission &&
      istDateKey(new Date(admission.start_date)) === todayKey;
    return {
      student: s,
      assignment,
      admission,
      payment: paymentSummaryFor(s.feeObligations ?? [], now),
      lifecycle,
      shift,
      oneDayAdmission,
    };
  });
}

function matchesStudentStatus(row: EnrichedStudent, filter: string): boolean {
  if (filter === 'all') return true;
  if (filter === 'active') return row.lifecycle === 'active';
  if (filter === 'old_student') return row.lifecycle === 'old_student';
  if (filter === 'left_student') return row.lifecycle === 'left_student';
  if (filter === 'full_day') return row.shift === 'full_day';
  if (filter === 'half_day') return row.shift === 'half_day';
  if (filter === 'one_day_admission') return row.oneDayAdmission;
  return true;
}

function matchesPaymentStatus(row: EnrichedStudent, filter: string): boolean {
  if (filter === 'all') return true;
  const p = row.payment;
  if (filter === 'paid') return p.status === 'paid';
  if (filter === 'pending') return p.status === 'pending';
  if (filter === 'overdue') return p.status === 'overdue';
  if (filter === 'overdue_1_7') return p.status === 'overdue' && p.overdueDays >= 1 && p.overdueDays <= 7;
  if (filter === 'overdue_8_15') return p.status === 'overdue' && p.overdueDays >= 8 && p.overdueDays <= 15;
  if (filter === 'overdue_16_plus') return p.status === 'overdue' && p.overdueDays >= 16;
  return true;
}

function matchesSearch(row: EnrichedStudent, raw?: string): boolean {
  const q = (raw ?? '').trim().toLowerCase();
  if (!q) return true;
  const s = row.student;
  const seatNumber = row.assignment?.seat?.seat_number ?? '';
  const code = studentCodeOf(s.student_id).toLowerCase();
  return (
    s.name.toLowerCase().includes(q) ||
    String(s.mobile ?? '').includes(q) ||
    String(seatNumber).toLowerCase().includes(q) ||
    code.includes(q)
  );
}

function compareRows(a: EnrichedStudent, b: EnrichedStudent, sortBy: string, sortOrder: string): number {
  const dir = sortOrder === 'asc' ? 1 : -1;
  let va: any;
  let vb: any;
  switch (sortBy) {
    case 'name':
      va = a.student.name.toLowerCase();
      vb = b.student.name.toLowerCase();
      break;
    case 'admission_date':
      va = a.admission ? new Date(a.admission.start_date).getTime() : 0;
      vb = b.admission ? new Date(b.admission.start_date).getTime() : 0;
      break;
    case 'seat_number':
      va = a.assignment?.seat?.seat_number ?? '';
      vb = b.assignment?.seat?.seat_number ?? '';
      break;
    case 'due_date':
      va = a.payment.dueDate ? Date.parse(a.payment.dueDate) : Number.MAX_SAFE_INTEGER;
      vb = b.payment.dueDate ? Date.parse(b.payment.dueDate) : Number.MAX_SAFE_INTEGER;
      break;
    case 'created_at':
    default:
      va = new Date(a.student.createdAt).getTime();
      vb = new Date(b.student.createdAt).getTime();
  }
  if (va < vb) return -1 * dir;
  if (va > vb) return 1 * dir;
  return 0;
}

function buildSummary(rows: EnrichedStudent[]): Record<string, number> {
  const summary = {
    all: rows.length,
    active: 0,
    fullDay: 0,
    halfDay: 0,
    oneDayAdmission: 0,
    oldStudent: 0,
    leftStudent: 0,
    paid: 0,
    pending: 0,
    overdue: 0,
    overdue1To7: 0,
    overdue8To15: 0,
    overdue16Plus: 0,
  };
  for (const r of rows) {
    if (r.lifecycle === 'active') {
      summary.active += 1;
      if (r.shift === 'full_day') summary.fullDay += 1;
      else summary.halfDay += 1;
      if (r.oneDayAdmission) summary.oneDayAdmission += 1;
    } else if (r.lifecycle === 'old_student') {
      summary.oldStudent += 1;
    } else {
      summary.leftStudent += 1;
    }
    if (r.payment.status === 'paid') summary.paid += 1;
    else if (r.payment.status === 'pending') summary.pending += 1;
    else {
      summary.overdue += 1;
      const d = r.payment.overdueDays;
      if (d >= 1 && d <= 7) summary.overdue1To7 += 1;
      else if (d >= 8 && d <= 15) summary.overdue8To15 += 1;
      else if (d >= 16) summary.overdue16Plus += 1;
    }
  }
  return summary;
}

function toListItem(row: EnrichedStudent) {
  const s = row.student;
  const seat = row.assignment?.seat ?? null;
  const room = seat?.room ?? null;
  const a = row.admission;
  return {
    id: s.student_id,
    studentCode: studentCodeOf(s.student_id),
    name: s.name,
    initials: initialsOf(s.name),
    mobile: e164(s.mobile),
    seat: seat
      ? {
          id: seat.seat_id,
          number: seat.seat_number,
          roomNumber: room?.name ?? null,
          floorNumber: floorNumberOf(room?.floor),
          roomType: roomTypeOf(room),
        }
      : null,
    admissionDate: a ? dateOnly(new Date(a.start_date)) : null,
    membership: a
      ? {
          plan: (a.feePlan?.billing_period ?? 'custom').toLowerCase(),
          shift: row.shift,
          validFrom: dateOnly(new Date(a.start_date)),
          validUntil: dateOnly(new Date(a.end_date)),
        }
      : null,
    payment: {
      status: row.payment.status,
      amountDue: row.payment.amountDue,
      currency: 'INR',
      dueDate: row.payment.dueDate,
      overdueDays: row.payment.overdueDays,
    },
    lifecycleStatus: row.lifecycle,
    isHistoricalRecord: row.lifecycle !== 'active',
    photoUrl: s.photo_url ?? null,
    createdAt: s.createdAt,
    updatedAt: s.updatedAt,
  };
}

function applyFilters(
  rows: EnrichedStudent[],
  q: Pick<StudentListQuery, 'studentStatus' | 'paymentStatus' | 'search' | 'sortBy' | 'sortOrder'>
): EnrichedStudent[] {
  return rows
    .filter(
      (r) =>
        matchesStudentStatus(r, q.studentStatus) &&
        matchesPaymentStatus(r, q.paymentStatus) &&
        matchesSearch(r, q.search)
    )
    .sort((a, b) => compareRows(a, b, q.sortBy, q.sortOrder));
}

async function findStudentOr404(prismaTenant: any, res: Response, studentId: string) {
  const student = await prismaTenant.student.findUnique({ where: { student_id: studentId } });
  if (!student) {
    fail(res, 'Student not found', 404, 'STUDENT_NOT_FOUND');
    return null;
  }
  return student;
}

// ---------------------------------------------------------------------------
// 1) GET /owner/students — list + summary + pagination
// ---------------------------------------------------------------------------
export const listStudents = async (req: Request, res: Response) => {
  try {
    const parsed = studentListQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Invalid filter', 400, 'INVALID_FILTER');
    }
    const q = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);
    const now = new Date();

    const allRows = await collectStudents(prismaTenant, now);
    const summary = buildSummary(allRows);
    const filtered = applyFilters(allRows, q);

    const totalRecords = filtered.length;
    const totalPages = Math.max(1, Math.ceil(totalRecords / q.limit));
    const start = (q.page - 1) * q.limit;
    const pageRows = filtered.slice(start, start + q.limit);

    return ok(
      res,
      {
        summary,
        appliedFilters: {
          studentStatus: q.studentStatus,
          paymentStatus: q.paymentStatus,
          search: q.search ?? null,
        },
        students: pageRows.map(toListItem),
        pagination: {
          page: q.page,
          limit: q.limit,
          totalRecords,
          totalPages,
          hasNext: q.page < totalPages,
          hasPrevious: q.page > 1,
        },
      },
      'Students retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] listStudents', err);
    return fail(res, 'Failed to fetch students', 500);
  }
};

// ---------------------------------------------------------------------------
// 2) GET /owner/students/search-suggestions?q=
// ---------------------------------------------------------------------------
export const searchStudentSuggestions = async (req: Request, res: Response) => {
  try {
    const parsed = searchSuggestionsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'q is required', 400, 'VALIDATION_FAILED');
    }
    const { q, limit } = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const students = await prismaTenant.student.findMany({
      where: {
        OR: [
          { name: { contains: q, mode: 'insensitive' } },
          { mobile: { contains: q } },
        ],
      },
      take: limit,
      orderBy: { name: 'asc' },
      select: {
        student_id: true,
        name: true,
        mobile: true,
        seatAssignments: {
          where: { status: 'ACTIVE' },
          select: { seat: { select: { seat_number: true } } },
        },
      },
    });

    return ok(
      res,
      students.map((s: any) => ({
        id: s.student_id,
        studentCode: studentCodeOf(s.student_id),
        name: s.name,
        mobile: e164(s.mobile),
        seatNumber: s.seatAssignments[0]?.seat?.seat_number ?? null,
      })),
      'Search suggestions retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] searchStudentSuggestions', err);
    return fail(res, 'Failed to fetch suggestions', 500);
  }
};

// ---------------------------------------------------------------------------
// 3) GET /owner/students/export?format=csv|xlsx
// ---------------------------------------------------------------------------
function csvEscape(value: unknown): string {
  const s = value === null || value === undefined ? '' : String(value);
  if (/[",\n\r]/.test(s)) return `"${s.replace(/"/g, '""')}"`;
  return s;
}

export const exportStudents = async (req: Request, res: Response) => {
  try {
    const parsed = exportQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Invalid filter', 400, 'INVALID_FILTER');
    }
    const q: ExportQuery = parsed.data;

    const tenantId = req.tenantId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);
    const now = new Date();

    const allRows = await collectStudents(prismaTenant, now);
    const filtered = applyFilters(allRows, q);

    const header = [
      'studentCode',
      'name',
      'mobile',
      'gender',
      'email',
      'seatNumber',
      'roomNumber',
      'floorNumber',
      'admissionDate',
      'plan',
      'shift',
      'validFrom',
      'validUntil',
      'paymentStatus',
      'amountDue',
      'dueDate',
      'overdueDays',
      'lifecycleStatus',
      'createdAt',
    ];

    const values = (row: EnrichedStudent) => {
      const item = toListItem(row);
      const s = row.student;
      return [
        item.studentCode,
        item.name,
        item.mobile,
        s.gender ?? '',
        s.email ?? '',
        item.seat?.number ?? '',
        item.seat?.roomNumber ?? '',
        item.seat?.floorNumber ?? '',
        item.admissionDate ?? '',
        item.membership?.plan ?? '',
        item.membership?.shift ?? '',
        item.membership?.validFrom ?? '',
        item.membership?.validUntil ?? '',
        item.payment.status,
        item.payment.amountDue,
        item.payment.dueDate ?? '',
        item.payment.overdueDays,
        item.lifecycleStatus,
        new Date(s.createdAt).toISOString(),
      ];
    };

    const stamp = now.toISOString().replace(/[:T]/g, '-').slice(0, 19);

    // Audit log: user, hub (tenant), timestamp, format, filters
    await prismaTenant.activityLog.create({
      data: {
        tenant_id: tenantId,
        actor_id: actorId,
        role,
        action: 'export_students',
        metadata: {
          format: q.format,
          studentStatus: q.studentStatus,
          paymentStatus: q.paymentStatus,
          search: q.search ?? null,
          rows: filtered.length,
        },
      },
    });

    if (q.format === 'csv') {
      const lines = [header.map(csvEscape).join(',')];
      for (const row of filtered) lines.push(values(row).map(csvEscape).join(','));
      const buffer = Buffer.from(lines.join('\r\n'), 'utf8');
      res.setHeader('Content-Type', 'text/csv; charset=utf-8');
      res.setHeader('Content-Disposition', `attachment; filename="students-${stamp}.csv"`);
      return res.status(200).send(buffer);
    }

    if (q.format === 'pdf') {
      const buffer = await buildReportPdf({
        title: 'Students Export',
        metaLines: [
          `Generated: ${now.toISOString()}`,
          `Rows: ${filtered.length}`,
          `Filters: status=${q.studentStatus} payment=${q.paymentStatus} search=${q.search ?? '-'}`,
        ],
        sections: [
          {
            columns: header.map((h) => ({ label: h })),
            rows: filtered.map((row) => values(row)),
          },
        ],
      });
      res.setHeader('Content-Type', 'application/pdf');
      res.setHeader('Content-Disposition', `attachment; filename="students-${stamp}.pdf"`);
      return res.status(200).send(buffer);
    }

    const workbook = new ExcelJS.Workbook();
    const sheet = workbook.addWorksheet('Students');
    sheet.columns = header.map((h) => ({ header: h, key: h, width: 18 }));
    for (const row of filtered) {
      const vals = values(row);
      sheet.addRow(header.reduce((acc, h, i) => ({ ...acc, [h]: vals[i] }), {}));
    }
    const buffer = (await workbook.xlsx.writeBuffer()) as Buffer;
    res.setHeader(
      'Content-Type',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    );
    res.setHeader('Content-Disposition', `attachment; filename="students-${stamp}.xlsx"`);
    return res.status(200).send(buffer);
  } catch (err) {
    console.error('[ownerStudentList] exportStudents', err);
    return fail(res, 'Failed to export students', 500);
  }
};

// ---------------------------------------------------------------------------
// 4) GET /owner/students/form-config
// ---------------------------------------------------------------------------
export const getStudentFormConfig = async (_req: Request, res: Response) => {
  return ok(
    res,
    {
      genders: [
        { value: 'male', label: 'Male' },
        { value: 'female', label: 'Female' },
        { value: 'other', label: 'Other' },
      ],
      documentTypes: [{ value: 'student_id_proof', label: 'Student ID proof' }],
      upload: {
        maxFileSizeMb: 5,
        allowedTypes: ['image/jpeg', 'image/png', 'application/pdf'],
      },
      mobileVerification: {
        mandatory: true,
        otpLength: 6,
        otpResendCooldownSeconds: 30,
      },
      optionalFields: ['email', 'whatsapp', 'collegeName', 'course'],
    },
    'Student form configuration retrieved'
  );
};

// ---------------------------------------------------------------------------
// 5) GET /owner/students/{studentId} — full profile
// ---------------------------------------------------------------------------
export const getStudentProfile = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const prismaTenant = getTenantPrisma(tenantId);
    const now = new Date();

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    // Sequential on purpose: each tenant query takes a pool connection (limit 5)
    const assignments = await prismaTenant.seatAssignment.findMany({
      where: { student_id: studentId },
      orderBy: { start_at: 'desc' },
      include: {
        seat: { include: { room: { include: { floor: true, roomType: true } } } },
        timeSlot: true,
      },
    });
    const admissions = await prismaTenant.admission.findMany({
      where: { student_id: studentId },
      orderBy: { start_date: 'desc' },
      include: { feePlan: true },
    });
    const obligations = await prismaTenant.feeObligation.findMany({
      where: { student_id: studentId },
    });
    const payments = await prismaTenant.payment.findMany({
      where: { student_id: studentId },
      select: { status: true, amount: true },
    });
    const requestCount = await prismaTenant.studentRequest.count({
      where: { student_id: studentId },
    });
    const refunds = await prismaTenant.refund.findMany({
      where: { student_id: studentId },
      select: { amount: true, status: true },
    });

    const activeAssignment = assignments.find((a: any) => a.status === 'ACTIVE') ?? null;
    const activeAdmission = admissions.find((a: any) => a.status === 'ACTIVE') ?? null;
    const payment = paymentSummaryFor(obligations, now);
    const lifecycle = lifecycleOf(student.status);
    const shift = shiftOf(activeAssignment?.timeSlot);

    const totalPaid = payments
      .filter((p: any) => p.status === 'SUCCESS')
      .reduce((s: number, p: any) => s + p.amount, 0);
    const totalDue = obligations
      .filter(
        (o: any) =>
          !['PAID', 'WAIVED', 'CANCELLED'].includes(o.status) && o.amount_due - o.amount_paid > 0.009
      )
      .reduce((s: number, o: any) => s + (o.amount_due - o.amount_paid), 0);
    const nextDue = obligations
      .filter(
        (o: any) =>
          !['PAID', 'WAIVED', 'CANCELLED'].includes(o.status) && o.amount_due - o.amount_paid > 0.009
      )
      .sort((a: any, b: any) => new Date(a.due_date).getTime() - new Date(b.due_date).getTime())[0];

    const seat = activeAssignment?.seat ?? null;
    const room = seat?.room ?? null;

    const documents = student.student_id_proof_url
      ? [
          {
            id: `doc_${studentId.slice(0, 8)}`,
            type: 'student_id_proof',
            fileName: 'student-id-proof',
            fileUrl: student.student_id_proof_url,
            verificationStatus: 'verified',
          },
        ]
      : [];

    const data = {
      id: student.student_id,
      studentCode: studentCodeOf(student.student_id),
      personal: {
        name: student.name,
        mobile: e164(student.mobile),
        whatsapp: student.whatsapp_number ? e164(student.whatsapp_number) : null,
        email: student.email ?? null,
        gender: student.gender ? student.gender.toLowerCase() : null,
        photoUrl: student.photo_url ?? null,
        aadhaarMasked: null,
        collegeName: student.college ?? null,
        course: student.course ?? null,
        documents,
      },
      admission: activeAdmission
        ? {
            id: activeAdmission.admission_id,
            admissionDate: dateOnly(new Date(activeAdmission.start_date)),
            lifecycleStatus: lifecycle,
            plan: (activeAdmission.feePlan?.billing_period ?? 'custom').toLowerCase(),
            planName: activeAdmission.feePlan?.name ?? null,
            shift,
            roomType: roomTypeOf(room),
            floorNumber: floorNumberOf(room?.floor),
            roomNumber: room?.name ?? null,
            seat: seat ? { id: seat.seat_id, number: seat.seat_number } : null,
            validFrom: dateOnly(new Date(activeAdmission.start_date)),
            validUntil: dateOnly(new Date(activeAdmission.end_date)),
            halfDayTiming:
              shift === 'half_day' && activeAssignment?.timeSlot
                ? {
                    start: String(activeAssignment.timeSlot.start_time).slice(0, 5),
                    end: String(activeAssignment.timeSlot.end_time).slice(0, 5),
                  }
                : null,
          }
        : null,
      fees: {
        planFee: activeAdmission?.fee_snapshot ?? 0,
        securityDeposit: 0,
        totalAdmissionAmount: activeAdmission?.fee_snapshot ?? 0,
        totalPaid,
        totalDue,
        currency: 'INR',
        paymentStatus: payment.status,
        nextDueDate: nextDue ? dateOnly(new Date(nextDue.due_date)) : null,
      },
      summary: {
        totalPayments: payments.length,
        totalAdmissions: admissions.length,
        totalSeatChanges: assignments.filter((a: any) => a.status === 'TRANSFERRED').length,
        totalRequests: requestCount,
        totalRefunds: refunds
          .filter((r: any) => r.status === 'COMPLETED')
          .reduce((s: number, r: any) => s + r.amount, 0),
      },
      createdAt: student.createdAt,
      updatedAt: student.updatedAt,
    };

    return ok(res, data, 'Student profile retrieved successfully');
  } catch (err) {
    console.error('[ownerStudentList] getStudentProfile', err);
    return fail(res, 'Failed to fetch student profile', 500);
  }
};

// ---------------------------------------------------------------------------
// 6) GET /owner/students/{studentId}/payments
// ---------------------------------------------------------------------------
export const getStudentPayments = async (req: Request, res: Response) => {
  try {
    const parsed = studentTabQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, 'Invalid pagination', 400, 'VALIDATION_FAILED');
    }
    const { page, limit } = parsed.data;
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const prismaTenant = getTenantPrisma(tenantId);
    const now = new Date();

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    const [payments, obligations] = await Promise.all([
      prismaTenant.payment.findMany({
        where: { student_id: studentId },
        orderBy: { createdAt: 'desc' },
      }),
      prismaTenant.feeObligation.findMany({ where: { student_id: studentId } }),
    ]);

    const totalPaid = payments
      .filter((p: any) => p.status === 'SUCCESS')
      .reduce((s: number, p: any) => s + p.amount, 0);
    const totalDue = obligations
      .filter(
        (o: any) =>
          !['PAID', 'WAIVED', 'CANCELLED'].includes(o.status) && o.amount_due - o.amount_paid > 0.009
      )
      .reduce((s: number, o: any) => s + (o.amount_due - o.amount_paid), 0);

    const statusMap: Record<string, string> = {
      INITIATED: 'initiated',
      PENDING: 'pending',
      SUCCESS: 'paid',
      FAILED: 'failed',
      CANCELLED: 'cancelled',
      REFUNDED: 'refunded',
    };

    const totalRecords = payments.length;
    const totalPages = Math.max(1, Math.ceil(totalRecords / limit));
    const start = (page - 1) * limit;
    const pageRows = payments.slice(start, start + limit);

    return ok(
      res,
      {
        summary: { totalPaid, totalDue, currency: 'INR' },
        payments: pageRows.map((p: any) => ({
          id: p.payment_id,
          receiptNumber: `SL-REC-${new Date(p.createdAt).getFullYear()}-${p.payment_id
            .replace(/-/g, '')
            .slice(0, 5)
            .toUpperCase()}`,
          admissionId: p.admission_id ?? null,
          purpose: p.admission_id ? 'admission' : 'fee',
          method: String(p.method ?? '').toLowerCase(),
          amount: p.amount,
          status: statusMap[p.status] ?? String(p.status).toLowerCase(),
          transactionReference: p.provider_payment_id ?? null,
          paidAt: p.status === 'SUCCESS' ? p.updatedAt : null,
          receiptUrl: p.receipt_url ?? null,
          createdAt: p.createdAt,
        })),
        pagination: { page, limit, totalRecords, totalPages },
      },
      'Student payments retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] getStudentPayments', err);
    return fail(res, 'Failed to fetch student payments', 500);
  }
};

// ---------------------------------------------------------------------------
// 7) GET /owner/students/{studentId}/history
// ---------------------------------------------------------------------------
export const getStudentHistory = async (req: Request, res: Response) => {
  try {
    const parsed = studentTabQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, 'Invalid pagination', 400, 'VALIDATION_FAILED');
    }
    const { page, limit } = parsed.data;
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    // Sequential on purpose: each tenant query takes a pool connection (limit 5)
    const admissions = await prismaTenant.admission.findMany({
      where: { student_id: studentId },
      orderBy: { start_date: 'desc' },
      include: { feePlan: true },
    });
    const assignments = await prismaTenant.seatAssignment.findMany({
      where: { student_id: studentId },
      orderBy: { start_at: 'desc' },
      include: { seat: true },
    });
    const payments = await prismaTenant.payment.findMany({
      where: { student_id: studentId, status: 'SUCCESS' },
      orderBy: { createdAt: 'desc' },
    });
    const requests = await prismaTenant.studentRequest.findMany({
      where: { student_id: studentId, status: { not: 'pending' } },
      orderBy: { decided_at: 'desc' },
    });
    const refunds = await prismaTenant.refund.findMany({
      where: { student_id: studentId },
      orderBy: { createdAt: 'desc' },
    });
    const lifecycleLogs = await prismaTenant.activityLog.findMany({
      where: { metadata: { path: ['studentId'], equals: studentId } },
      orderBy: { timestamp: 'desc' },
      take: 100,
    });

    type Event = {
      id: string;
      type: string;
      title: string;
      description: string;
      actor: { id: string | null; name: string | null; role: string };
      occurredAt: Date;
      metadata: Record<string, unknown>;
    };

    const events: Event[] = [];
    const systemActor = { id: null, name: null, role: 'system' };

    for (const a of admissions) {
      events.push({
        id: a.admission_id,
        type: 'admission_created',
        title: 'Student admitted',
        description: `${a.feePlan?.name ?? 'Fee plan'} plan (${a.status}).`,
        actor: a.created_by ? { id: a.created_by, name: null, role: 'owner' } : systemActor,
        occurredAt: new Date(a.createdAt),
        metadata: { admissionId: a.admission_id, status: a.status },
      });
    }

    for (const asg of assignments) {
      const type =
        asg.status === 'TRANSFERRED'
          ? 'seat_transferred'
          : asg.status === 'CLOSED'
            ? 'seat_vacated'
            : 'seat_allocated';
      const title =
        type === 'seat_transferred'
          ? 'Seat transferred'
          : type === 'seat_vacated'
            ? 'Seat released'
            : 'Seat allocated';
      events.push({
        id: asg.assignment_id,
        type,
        title,
        description: `Seat ${asg.seat?.seat_number ?? '?'} (${asg.status}).`,
        actor: asg.assigned_by
          ? { id: asg.assigned_by, name: null, role: 'owner' }
          : systemActor,
        occurredAt: new Date(asg.status === 'ACTIVE' ? asg.createdAt : asg.updatedAt),
        metadata: { seatId: asg.seat_id, seatNumber: asg.seat?.seat_number ?? null },
      });
    }

    for (const p of payments) {
      events.push({
        id: p.payment_id,
        type: 'payment_received',
        title: 'Payment received',
        description: `INR ${p.amount} via ${String(p.method).toLowerCase()}.`,
        actor: p.created_by ? { id: p.created_by, name: null, role: 'owner' } : systemActor,
        occurredAt: new Date(p.updatedAt),
        metadata: { paymentId: p.payment_id, amount: p.amount, method: p.method },
      });
    }

    for (const r of refunds) {
      events.push({
        id: r.refund_id,
        type: 'refund_processed',
        title: 'Refund processed',
        description: `INR ${r.amount} refunded${r.reason ? `: ${r.reason}` : ''}.`,
        actor: r.created_by ? { id: r.created_by, name: null, role: 'owner' } : systemActor,
        occurredAt: new Date(r.createdAt),
        metadata: { refundId: r.refund_id, amount: r.amount, status: r.status },
      });
    }

    for (const rq of requests) {
      events.push({
        id: rq.request_id,
        type: 'request_decided',
        title: `Request ${rq.status}`,
        description: `${rq.title} (${rq.category}).`,
        actor: rq.decided_by
          ? { id: rq.decided_by, name: null, role: 'owner' }
          : systemActor,
        occurredAt: new Date(rq.decided_at ?? rq.updatedAt),
        metadata: { requestId: rq.request_id, status: rq.status, category: rq.category },
      });
    }

    for (const log of lifecycleLogs) {
      if (!String(log.action).startsWith('student_lifecycle')) continue;
      const md = (log.metadata ?? {}) as Record<string, any>;
      events.push({
        id: log.log_id,
        type: 'lifecycle_changed',
        title: 'Lifecycle status changed',
        description: `Status set to ${md.to ?? '?'}${md.reason ? `: ${md.reason}` : ''}.`,
        actor: { id: log.actor_id, name: null, role: String(log.role).toLowerCase() },
        occurredAt: new Date(log.timestamp),
        metadata: md,
      });
    }

    events.sort((a, b) => b.occurredAt.getTime() - a.occurredAt.getTime());

    const totalRecords = events.length;
    const totalPages = Math.max(1, Math.ceil(totalRecords / limit));
    const start = (page - 1) * limit;
    const pageRows = events.slice(start, start + limit);

    return ok(
      res,
      {
        events: pageRows.map((e) => ({ ...e, occurredAt: e.occurredAt.toISOString() })),
        pagination: { page, limit, totalRecords, totalPages },
      },
      'Student history retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] getStudentHistory', err);
    return fail(res, 'Failed to fetch student history', 500);
  }
};

// ---------------------------------------------------------------------------
// 8) PATCH /owner/students/{studentId} — update personal details
// ---------------------------------------------------------------------------
export const updateStudentDetails = async (req: Request, res: Response) => {
  try {
    const parsed = updateStudentSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const input: UpdateStudentInput = parsed.data;
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    const updates: Record<string, unknown> = {};
    if (input.name !== undefined) updates.name = input.name;
    if (input.whatsapp !== undefined) updates.whatsapp_number = input.whatsapp;
    if (input.email !== undefined) updates.email = input.email || null;
    if (input.gender !== undefined) updates.gender = input.gender.toUpperCase();
    if (input.collegeName !== undefined) updates.college = input.collegeName;
    if (input.course !== undefined) updates.course = input.course;

    if (input.mobile !== undefined && input.mobile !== student.mobile) {
      // New mobile must be verified before it is treated as verified
      let verificationToken = input.verificationToken;
      if (!verificationToken && input.mobileVerificationId) {
        verificationToken =
          (await getVerificationTokenById(input.mobileVerificationId)) ?? undefined;
      }
      if (!verificationToken) {
        return fail(res, 'Mobile verification is required', 422, 'MOBILE_NOT_VERIFIED');
      }
      const record = await getVerification(verificationToken);
      if (!record) {
        return fail(res, 'Mobile verification not found or expired', 410, 'VERIFICATION_EXPIRED');
      }
      if (!record.verified) {
        return fail(res, 'Mobile number not verified', 422, 'MOBILE_NOT_VERIFIED');
      }
      if (record.phone !== input.mobile) {
        return fail(res, 'Verification does not match the submitted mobile', 422, 'VERIFICATION_MISMATCH');
      }
      if (record.tenantId && record.tenantId !== tenantId) {
        return fail(res, 'Verification not valid for this tenant', 403, 'VERIFICATION_SCOPE');
      }

      const duplicate = await prismaTenant.student.findFirst({
        where: { mobile: input.mobile, NOT: { student_id: studentId } },
      });
      if (duplicate) {
        return fail(res, 'Student with this mobile already exists', 409, 'DUPLICATE_MOBILE');
      }

      updates.mobile = input.mobile;
      await consumeVerification(verificationToken);
    }

    if (Object.keys(updates).length === 0) {
      return fail(res, 'No valid fields supplied', 400, 'VALIDATION_FAILED');
    }

    const updated = await prismaTenant.student.update({
      where: { student_id: studentId },
      data: updates,
    });

    return ok(
      res,
      { student: { ...mapStudentToDoc(updated), studentCode: studentCodeOf(studentId) } },
      'Student updated successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] updateStudentDetails', err);
    return fail(res, 'Failed to update student', 500);
  }
};

// ---------------------------------------------------------------------------
// 9) POST /owner/students/{studentId}/seat-transfers
// ---------------------------------------------------------------------------
export const transferStudentSeat = async (req: Request, res: Response) => {
  try {
    const parsed = seatTransferSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { targetSeatId, effectiveAt, reason, notes } = parsed.data;
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    let effectiveDate: Date | null = null;
    if (effectiveAt) {
      effectiveDate = new Date(effectiveAt);
      if (Number.isNaN(effectiveDate.getTime())) {
        return fail(res, 'effectiveAt must be a valid date-time', 400, 'VALIDATION_FAILED');
      }
    }

    const targetSeat = await prismaTenant.seat.findFirst({
      where: { seat_id: targetSeatId, tenant_id: tenantId },
      include: { room: true },
    });
    if (!targetSeat) return fail(res, 'Target seat not found', 404, 'SEAT_NOT_FOUND');
    if (targetSeat.status !== 'ACTIVE') {
      return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
    }

    const activeAssignment = await prismaTenant.seatAssignment.findFirst({
      where: { student_id: studentId, status: 'ACTIVE' },
      orderBy: { start_at: 'desc' },
    });
    if (!activeAssignment) {
      return fail(res, 'Student has no active seat assignment', 409, 'NO_ACTIVE_ASSIGNMENT');
    }
    if (activeAssignment.seat_id === targetSeatId) {
      return fail(res, 'Student is already on this seat', 409, 'ALREADY_ON_SEAT');
    }

    // Availability: any active occupant with same/unknown slot blocks the transfer
    const occupants = await prismaTenant.seatAssignment.findMany({
      where: { seat_id: targetSeatId, status: 'ACTIVE' },
    });
    const slot = activeAssignment.slot_id;
    const conflict = occupants.some(
      (o: any) => o.student_id !== studentId && (!o.slot_id || !slot || o.slot_id === slot)
    );
    if (conflict) {
      return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
    }

    const now = new Date();
    const result = await prisma.$transaction(async (tx: any) => {
      await tx.seatAssignment.update({
        where: { assignment_id: activeAssignment.assignment_id },
        data: { status: 'TRANSFERRED', end_at: now },
      });
      const created = await tx.seatAssignment.create({
        data: {
          tenant_id: tenantId,
          admission_id: activeAssignment.admission_id,
          student_id: studentId,
          seat_id: targetSeatId,
          slot_id: activeAssignment.slot_id,
          start_at: now,
          assigned_by: actorId,
          status: 'ACTIVE',
        },
      });
      await tx.activityLog.create({
        data: {
          tenant_id: tenantId,
          actor_id: actorId,
          role,
          action: 'seat_transfer',
          metadata: {
            studentId,
            fromSeatId: activeAssignment.seat_id,
            toSeatId: targetSeatId,
            effectiveAt: effectiveDate ? effectiveDate.toISOString() : now.toISOString(),
            reason: reason ?? null,
            notes: notes ?? null,
          },
        },
      });
      return created;
    }, { timeout: 30_000, maxWait: 10_000 });

    return ok(
      res,
      {
        assignmentId: result.assignment_id,
        fromSeatId: activeAssignment.seat_id,
        toSeatId: targetSeatId,
        seat: {
          id: targetSeat.seat_id,
          number: targetSeat.seat_number,
          roomNumber: targetSeat.room?.name ?? null,
        },
        effectiveAt: (effectiveDate ?? now).toISOString(),
      },
      'Seat transferred successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] transferStudentSeat', err);
    return fail(res, 'Failed to transfer seat', 500);
  }
};

// ---------------------------------------------------------------------------
// 10) PATCH /owner/students/{studentId}/lifecycle
// ---------------------------------------------------------------------------
export const changeStudentLifecycle = async (req: Request, res: Response) => {
  try {
    const parsed = lifecycleSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { status, effectiveDate, reason } = parsed.data;
    const tenantId = req.tenantId as string;
    const studentId = req.params.studentId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const student = await findStudentOr404(prismaTenant, res, studentId);
    if (!student) return;

    const from = lifecycleOf(student.status);
    const effectiveAt = effectiveDate ? new Date(`${effectiveDate}T00:00:00+05:30`) : new Date();
    if (Number.isNaN(effectiveAt.getTime())) {
      return fail(res, 'effectiveDate must be YYYY-MM-DD', 400, 'VALIDATION_FAILED');
    }

    const left = status === 'left_student';

    await prisma.$transaction(async (tx: any) => {
      if (left) {
        // Release active seat + end active admissions; keep all history
        await tx.seatAssignment.updateMany({
          where: { student_id: studentId, status: 'ACTIVE' },
          data: { status: 'CLOSED', end_at: effectiveAt },
        });
        await tx.admission.updateMany({
          where: { student_id: studentId, status: 'ACTIVE' },
          data: {
            status: 'CANCELLED',
            cancellation_reason: reason ?? 'Membership discontinued',
            end_date: effectiveAt,
          },
        });
      }

      await tx.student.update({
        where: { student_id: studentId },
        data: { status },
      });

      await tx.activityLog.create({
        data: {
          tenant_id: tenantId,
          actor_id: actorId,
          role,
          action: 'student_lifecycle',
          metadata: {
            studentId,
            from,
            to: status,
            effectiveDate: effectiveDate ?? istDateKey(new Date()),
            reason: reason ?? null,
          },
        },
      });
    }, { timeout: 30_000, maxWait: 10_000 });

    return ok(
      res,
      { studentId, status, from, effectiveDate: effectiveDate ?? istDateKey(new Date()) },
      'Student lifecycle updated successfully'
    );
  } catch (err) {
    console.error('[ownerStudentList] changeStudentLifecycle', err);
    return fail(res, 'Failed to update student lifecycle', 500);
  }
};
