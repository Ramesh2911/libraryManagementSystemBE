import { Request, Response } from 'express';
import crypto from 'crypto';
import { prisma, getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import { ok, fail } from '../utils/response';
import {
  admissionRoomsQuerySchema,
  admissionSeatsQuerySchema,
  feeQuoteSchema,
  createOwnerAdmissionSchema,
  type FeeQuoteInput,
  type CreateOwnerAdmissionInput,
} from '../validations/ownerAdmission.validation';

const QUOTE_TTL_SEC = 900; // 15 minutes
const RESERVATION_TTL_SEC = 1800; // 30 minutes
const IDEM_TTL_SEC = 86400; // 24 hours

const PLAN_TO_BILLING: Record<string, string> = {
  one_day: 'DAILY',
  monthly: 'MONTHLY',
  quarterly: 'QUARTERLY',
  half_yearly: 'HALF_YEARLY',
  yearly: 'YEARLY',
  manual: 'CUSTOM',
};

const PLAN_MONTHS: Record<string, number> = {
  monthly: 1,
  quarterly: 3,
  half_yearly: 6,
  yearly: 12,
};

const PLAN_LABELS: Record<string, string> = {
  one_day: 'One Day',
  monthly: 'Monthly',
  quarterly: 'Quarterly',
  half_yearly: 'Half Yearly',
  yearly: 'Yearly',
  manual: 'Manual',
};

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function istDateKey(d: Date): string {
  const t = new Date(d.getTime() + 5.5 * 3600 * 1000);
  const m = String(t.getUTCMonth() + 1).padStart(2, '0');
  const day = String(t.getUTCDate()).padStart(2, '0');
  return `${t.getUTCFullYear()}-${m}-${day}`;
}

function startOfDayIST(yyyyMmDd: string): Date {
  return new Date(`${yyyyMmDd}T00:00:00+05:30`);
}

function endOfDayIST(yyyyMmDd: string): Date {
  return new Date(`${yyyyMmDd}T23:59:59+05:30`);
}

function round2(n: number): number {
  return Math.round(n * 100) / 100;
}

function normalizeType(name: string): string {
  return name.toLowerCase().replace(/[\s-]+/g, '_');
}

function floorNumber(name: string | null | undefined): number | null {
  if (!name) return null;
  const digits = name.replace(/\D/g, '');
  return digits ? Number(digits) : null;
}

function compareSeatNumbers(a: string, b: string): number {
  const na = Number(a);
  const nb = Number(b);
  if (!Number.isNaN(na) && !Number.isNaN(nb)) return na - nb;
  return String(a).localeCompare(String(b));
}

type ResolvedFee = {
  planFee: number;
  planName: string;
  securityDeposit: number;
  billingPeriod: string;
};

/** Server-authoritative fee: FeePlan first, RoomTypePricing fallback, manual inline. */
async function resolveFee(
  prismaTenant: any,
  tenantId: string,
  q: FeeQuoteInput
): Promise<ResolvedFee> {
  if (q.plan === 'manual' && q.manualPlan) {
    return {
      planFee: round2(q.manualPlan.fee),
      planName: q.manualPlan.name,
      securityDeposit: round2(q.manualPlan.securityDeposit),
      billingPeriod: 'CUSTOM',
    };
  }

  const billingPeriod = PLAN_TO_BILLING[q.plan] ?? 'CUSTOM';

  const feePlan = await prismaTenant.feePlan.findFirst({
    where: { tenant_id: tenantId, billing_period: billingPeriod, status: 'active' },
    orderBy: { createdAt: 'desc' },
  });

  // Room-type pricing (deposit + fallback fee)
  let pricing: any = null;
  if (q.roomType) {
    const roomTypes = await prismaTenant.roomType.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      include: { pricings: true },
    });
    pricing =
      roomTypes.find((rt: any) => normalizeType(rt.name) === normalizeType(q.roomType!))
        ?.pricings?.[0] ?? null;
  }

  const half = q.timeSlot === 'half_day';
  const monthlyFee =
    half && pricing?.half_day_enabled && pricing.half_day_monthly_fee_per_seat != null
      ? pricing.half_day_monthly_fee_per_seat
      : pricing?.full_day_monthly_fee_per_seat ?? null;
  const deposit =
    half && pricing?.half_day_security_deposit != null
      ? pricing.half_day_security_deposit
      : pricing?.full_day_security_deposit ?? 0;

  if (feePlan) {
    return {
      planFee: round2(feePlan.amount),
      planName: feePlan.name,
      securityDeposit: round2(deposit),
      billingPeriod,
    };
  }

  if (monthlyFee != null) {
    const planFee =
      q.plan === 'one_day'
        ? round2(monthlyFee / 30)
        : round2(monthlyFee * (PLAN_MONTHS[q.plan] ?? 1));
    return {
      planFee,
      planName: `${PLAN_LABELS[q.plan] ?? q.plan}${q.roomType ? ` ${q.roomType.toUpperCase()}` : ''}`,
      securityDeposit: round2(deposit),
      billingPeriod,
    };
  }

  throw Object.assign(new Error('No pricing configured for this plan/room type'), {
    code: 'PRICING_NOT_CONFIGURED',
  });
}

async function findSlotId(prismaTenant: any, tenantId: string, timeSlot: 'full_day' | 'half_day') {
  const slots = await prismaTenant.timeSlot.findMany({
    where: { tenant_id: tenantId, status: 'active' },
    orderBy: { createdAt: 'asc' },
  });
  const needle = timeSlot === 'half_day' ? 'half' : 'full';
  return slots.find((s: any) => String(s.name).toLowerCase().includes(needle))?.slot_id ?? null;
}

// ---------------------------------------------------------------------------
// 1) GET /owner/admissions/configuration
// ---------------------------------------------------------------------------
export const getAdmissionConfiguration = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const floors = await prismaTenant.floor.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      orderBy: { name: 'asc' },
    });
    const roomTypes = await prismaTenant.roomType.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      orderBy: { name: 'asc' },
    });

    const seen = new Set<string>();
    const roomTypeCodes: string[] = [];
    for (const rt of roomTypes) {
      const code = normalizeType(rt.name);
      if (!seen.has(code)) {
        seen.add(code);
        roomTypeCodes.push(code);
      }
    }

    return ok(
      res,
      {
        hubId: tenantId,
        floors: floors.map((f: any, i: number) => ({
          number: floorNumber(f.name) ?? i + 1,
          label: f.name,
        })),
        roomTypes: roomTypeCodes,
        plans: Object.keys(PLAN_LABELS).map((code) => ({
          code,
          label: PLAN_LABELS[code]!,
          enabled: true,
        })),
        timeSlots: [
          { code: 'full_day', label: 'Full Day' },
          { code: 'half_day', label: 'Half Day' },
        ],
        rules: {
          allowHalfDay: true,
          allowOneDay: true,
          allowManualPlan: true,
          requireSecurityDeposit: true,
        },
      },
      'Admission configuration retrieved'
    );
  } catch (err) {
    console.error('[ownerAdmission] getAdmissionConfiguration', err);
    return fail(res, 'Failed to fetch admission configuration', 500);
  }
};

// ---------------------------------------------------------------------------
// 2) GET /owner/admissions/rooms?floorNumber=&roomType=
// ---------------------------------------------------------------------------
export const getAdmissionRooms = async (req: Request, res: Response) => {
  try {
    const parsed = admissionRoomsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Invalid filter', 400, 'INVALID_FILTER');
    }
    const { floorNumber: fn, roomType } = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const rooms = await prismaTenant.readingRoom.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      include: {
        floor: true,
        roomType: true,
        _count: { select: { seats: { where: { status: 'ACTIVE' } } } },
      },
      orderBy: { name: 'asc' },
    });

    const filtered = rooms.filter((r: any) => {
      if (fn !== undefined && floorNumber(r.floor?.name) !== fn) return false;
      if (roomType) {
        const code = normalizeType(r.roomType?.name ?? r.type ?? '');
        if (code !== normalizeType(roomType)) return false;
      }
      return true;
    });

    return ok(
      res,
      {
        rooms: filtered.map((r: any) => ({
          id: r.room_id,
          number: r.name,
          floorNumber: floorNumber(r.floor?.name),
          roomType: normalizeType(r.roomType?.name ?? r.type ?? 'unknown'),
          totalSeats: r._count?.seats ?? 0,
        })),
      },
      'Rooms retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerAdmission] getAdmissionRooms', err);
    return fail(res, 'Failed to fetch rooms', 500);
  }
};

// ---------------------------------------------------------------------------
// 3) GET /owner/admissions/seats?roomId=&startDate=&endDate=&timeSlot=
// ---------------------------------------------------------------------------
export const getAdmissionSeatAvailability = async (req: Request, res: Response) => {
  try {
    const parsed = admissionSeatsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Invalid query', 400, 'INVALID_FILTER');
    }
    const { roomId, startDate, endDate, timeSlot } = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    if (endDate < startDate) {
      return fail(res, 'endDate must be on or after startDate', 400, 'INVALID_FILTER');
    }

    const room = await prismaTenant.readingRoom.findFirst({
      where: { room_id: roomId, tenant_id: tenantId },
    });
    if (!room) return fail(res, 'Room not found', 404, 'ROOM_NOT_FOUND');

    const from = startOfDayIST(startDate);
    const to = endOfDayIST(endDate);

    const seats = await prismaTenant.seat.findMany({
      where: { room_id: roomId, tenant_id: tenantId, status: 'ACTIVE' },
      include: {
        assignments: {
          where: {
            status: 'ACTIVE',
            start_at: { lte: to },
            OR: [{ end_at: null }, { end_at: { gte: from } }],
          },
          include: {
            student: { select: { student_id: true, name: true } },
            timeSlot: true,
          },
        },
      },
    });

    // Reserved seats (Redis hold from POST /owner/admissions)
    const resKeys = seats.map((s: any) => `seat_reservation:${s.seat_id}`);
    const resValues = resKeys.length ? await redis.mget(...resKeys) : [];

    const seatDocs = seats
      .map((seat: any, idx: number) => {
        const reserved = !!resValues[idx];
        const allocations = seat.assignments.map((a: any) => {
          const half = String(a.timeSlot?.name ?? '')
            .toLowerCase()
            .includes('half');
          return {
            studentId: a.student?.student_id ?? null,
            studentName: a.student?.name ?? null,
            timeSlot: half ? 'half_day' : 'full_day',
            startTime: a.timeSlot?.start_time ? String(a.timeSlot.start_time).slice(0, 5) : null,
            endTime: a.timeSlot?.end_time ? String(a.timeSlot.end_time).slice(0, 5) : null,
          };
        });

        let status: 'available' | 'occupied' | 'reserved' | 'half_day';
        if (reserved) {
          status = 'reserved';
        } else if (seat.assignments.length === 0) {
          status = 'available';
        } else {
          const allHalf = seat.assignments.every((a: any) =>
            String(a.timeSlot?.name ?? '')
              .toLowerCase()
              .includes('half')
          );
          if (!allHalf || timeSlot === 'full_day' || seat.assignments.length > 1) {
            status = 'occupied';
          } else {
            status = 'half_day';
          }
        }

        return {
          id: seat.seat_id,
          number: seat.seat_number,
          status,
          allocations,
          ...(status === 'half_day' ? { availableSlot: null } : {}),
        };
      })
      .sort((a: any, b: any) => compareSeatNumbers(a.number, b.number));

    return ok(
      res,
      {
        roomId,
        startDate,
        endDate,
        timeSlot,
        seats: seatDocs,
      },
      'Seat availability retrieved'
    );
  } catch (err) {
    console.error('[ownerAdmission] getAdmissionSeatAvailability', err);
    return fail(res, 'Failed to fetch seat availability', 500);
  }
};

// ---------------------------------------------------------------------------
// 4) POST /owner/admissions/fee-quote
// ---------------------------------------------------------------------------
export const quoteAdmissionFee = async (req: Request, res: Response) => {
  try {
    const parsed = feeQuoteSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const q = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    let fee: ResolvedFee;
    try {
      fee = await resolveFee(prismaTenant, tenantId, q);
    } catch (e: any) {
      if (e?.code === 'PRICING_NOT_CONFIGURED') {
        return fail(res, e.message, 422, 'PRICING_NOT_CONFIGURED');
      }
      throw e;
    }

    const totalDue = round2(fee.planFee + fee.securityDeposit);
    const quoteId = `q_${crypto.randomUUID()}`;
    const expiresAt = new Date(Date.now() + QUOTE_TTL_SEC * 1000);

    await redis.set(
      `admission_quote:${quoteId}`,
      JSON.stringify({
        quoteId,
        roomType: q.roomType ?? null,
        plan: q.plan,
        planName: fee.planName,
        billingPeriod: fee.billingPeriod,
        timeSlot: q.timeSlot,
        startDate: q.startDate,
        endDate: q.endDate,
        planFee: fee.planFee,
        securityDeposit: fee.securityDeposit,
        totalDue,
        expiresAt: expiresAt.toISOString(),
      }),
      'EX',
      QUOTE_TTL_SEC
    );

    return ok(
      res,
      {
        currency: 'INR',
        plan: q.plan,
        planName: fee.planName,
        timeSlot: q.timeSlot,
        startDate: q.startDate,
        endDate: q.endDate,
        planFee: fee.planFee,
        securityDeposit: fee.securityDeposit,
        discount: 0,
        tax: 0,
        totalDue,
        quoteId,
        expiresAt: expiresAt.toISOString(),
      },
      'Admission fee calculated'
    );
  } catch (err) {
    console.error('[ownerAdmission] quoteAdmissionFee', err);
    return fail(res, 'Failed to calculate admission fee', 500);
  }
};

// ---------------------------------------------------------------------------
// 5) POST /owner/admissions — draft + seat reservation (idempotent)
// ---------------------------------------------------------------------------
export const createOwnerAdmission = async (req: Request, res: Response) => {
  try {
    const parsed = createOwnerAdmissionSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const data: CreateOwnerAdmissionInput = parsed.data;
    const tenantId = req.tenantId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const idemKey = req.headers['idempotency-key'];
    const idemRedisKey =
      typeof idemKey === 'string' && idemKey.trim()
        ? `idem_admission:${tenantId}:${idemKey.trim()}`
        : null;
    if (idemRedisKey) {
      const cached = await redis.get(idemRedisKey);
      if (cached) {
        const stored = JSON.parse(cached);
        return res.status(stored.status).json(stored.body);
      }
    }

    // Server-authoritative quote
    const quoteRaw = await redis.get(`admission_quote:${data.quoteId}`);
    if (!quoteRaw) {
      return fail(res, 'Quote expired or not found', 422, 'QUOTE_EXPIRED');
    }
    const quote = JSON.parse(quoteRaw);
    if (quote.plan !== data.plan || quote.startDate !== data.startDate || quote.endDate !== data.endDate) {
      return fail(res, 'Request does not match the quoted plan/dates', 422, 'QUOTE_MISMATCH');
    }

    const student = await prismaTenant.student.findUnique({
      where: { student_id: data.studentId },
      include: { admissions: { where: { status: 'ACTIVE' }, select: { admission_id: true } } },
    });
    if (!student) return fail(res, 'Student not found', 404, 'STUDENT_NOT_FOUND');
    if (student.admissions.length > 0) {
      return fail(res, 'Student already has an active admission', 409, 'ADMISSION_ALREADY_ACTIVE');
    }

    const seat = await prismaTenant.seat.findFirst({
      where: { seat_id: data.seatId, tenant_id: tenantId },
      include: { room: { include: { floor: true, roomType: true } } },
    });
    if (!seat) return fail(res, 'Seat not found', 404, 'SEAT_NOT_FOUND');
    if (seat.status !== 'ACTIVE') {
      return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
    }
    const heldBy = await redis.get(`seat_reservation:${data.seatId}`);
    if (heldBy) {
      return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
    }

    const slotId = await findSlotId(prismaTenant, tenantId, data.timeSlot);
    const startDate = startOfDayIST(data.startDate);
    const endDate = endOfDayIST(data.endDate);
    const reservationExpiresAt = new Date(Date.now() + RESERVATION_TTL_SEC * 1000);
    const totalDue = Number(quote.totalDue);

    // Base prisma.$transaction + set_config (tenant-scoped tx pattern)
    const result = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;

      const occupants = await tx.seatAssignment.findMany({
        where: { seat_id: data.seatId, tenant_id: tenantId, status: 'ACTIVE' },
      });
      const conflict = occupants.some(
        (o: any) => (!o.slot_id || !slotId || o.slot_id === slotId) && o.student_id !== data.studentId
      );
      if (conflict) {
        throw Object.assign(new Error('Seat is no longer available'), {
          code: 'SEAT_NO_LONGER_AVAILABLE',
        });
      }

      // Resolve or create fee plan (plan_id is a required FK)
      const billingPeriod = String(quote.billingPeriod ?? 'CUSTOM');
      let feePlan = await tx.feePlan.findFirst({
        where: { tenant_id: tenantId, billing_period: billingPeriod, status: 'active' },
      });
      if (!feePlan) {
        feePlan = await tx.feePlan.create({
          data: {
            tenant_id: tenantId,
            library_id: seat.room.library_id,
            name: String(quote.planName ?? data.plan),
            billing_period: billingPeriod,
            amount: Number(quote.planFee ?? totalDue),
            status: 'active',
          },
        });
      }

      const admission = await tx.admission.create({
        data: {
          tenant_id: tenantId,
          student_id: data.studentId,
          plan_id: feePlan.plan_id,
          start_date: startDate,
          end_date: endDate,
          fee_snapshot: totalDue,
          status: 'PENDING_PAYMENT',
          created_by: actorId,
        },
      });

      const assignment = await tx.seatAssignment.create({
        data: {
          tenant_id: tenantId,
          admission_id: admission.admission_id,
          student_id: data.studentId,
          seat_id: data.seatId,
          slot_id: slotId,
          start_at: startDate,
          assigned_by: actorId,
          status: 'ACTIVE',
        },
      });

      const period = `${startDate.getUTCFullYear()}-${String(startDate.getUTCMonth() + 1).padStart(2, '0')}`;
      const obligation = await tx.feeObligation.create({
        data: {
          tenant_id: tenantId,
          student_id: data.studentId,
          admission_id: admission.admission_id,
          billing_period: period,
          due_date: startDate,
          amount_due: totalDue,
          amount_paid: 0,
          status: 'DUE',
        },
      });

      await tx.activityLog.create({
        data: {
          tenant_id: tenantId,
          actor_id: actorId,
          role,
          action: 'admission_created',
          metadata: {
            admissionId: admission.admission_id,
            studentId: data.studentId,
            seatId: data.seatId,
            plan: data.plan,
            timeSlot: data.timeSlot,
            quoteId: data.quoteId,
            totalDue,
          },
        },
      });

      return { admission, assignment, obligation, feePlan };
    }, { timeout: 30_000, maxWait: 10_000 });

    // Post-commit side effects (best effort)
    await redis.del(`admission_quote:${data.quoteId}`);
    await redis.set(
      `seat_reservation:${data.seatId}`,
      result.admission.admission_id,
      'EX',
      RESERVATION_TTL_SEC
    );
    await redis.set(
      `admission_reservation:${result.admission.admission_id}`,
      reservationExpiresAt.toISOString(),
      'EX',
      RESERVATION_TTL_SEC
    );

    const body = {
      success: true,
      statusCode: 201,
      message: 'Admission created and seat reserved',
      data: {
        admissionId: result.admission.admission_id,
        studentId: data.studentId,
        seat: {
          id: seat.seat_id,
          number: seat.seat_number,
          roomId: seat.room.room_id,
          roomNumber: seat.room.name,
          floorNumber: floorNumber(seat.room.floor?.name),
          roomType: normalizeType(seat.room.roomType?.name ?? seat.room.type ?? 'unknown'),
        },
        plan: data.plan,
        timeSlot: data.timeSlot,
        startDate: data.startDate,
        endDate: data.endDate,
        fee: {
          planFee: Number(quote.planFee ?? 0),
          securityDeposit: Number(quote.securityDeposit ?? 0),
          totalDue,
          currency: 'INR',
        },
        status: 'awaiting_payment',
        reservationExpiresAt: reservationExpiresAt.toISOString(),
      },
      timestamp: new Date().toISOString(),
    };

    if (idemRedisKey) {
      await redis.set(idemRedisKey, JSON.stringify({ status: 201, body }), 'EX', IDEM_TTL_SEC);
    }

    return res.status(201).json(body);
  } catch (err: any) {
    if (err?.code === 'SEAT_NO_LONGER_AVAILABLE') {
      return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
    }
    if (err?.name === 'ZodError') {
      return fail(res, err.issues?.[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    console.error('[ownerAdmission] createOwnerAdmission', err);
    return fail(res, 'Failed to create admission', 500);
  }
};

// ---------------------------------------------------------------------------
// 6) GET /owner/admissions/{admissionId}
// ---------------------------------------------------------------------------
export const getAdmissionDetails = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const admissionId = req.params.admissionId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const admission = await prismaTenant.admission.findFirst({
      where: { admission_id: admissionId, tenant_id: tenantId },
      include: {
        feePlan: true,
        student: {
          select: {
            student_id: true,
            name: true,
            mobile: true,
            email: true,
            gender: true,
            status: true,
          },
        },
        seatAssignments: {
          where: { status: 'ACTIVE' },
          include: {
            seat: { include: { room: { include: { floor: true } } } },
            timeSlot: true,
          },
        },
        feeObligations: { orderBy: { due_date: 'asc' } },
        payments: { orderBy: { createdAt: 'desc' } },
      },
    });
    if (!admission) return fail(res, 'Admission not found', 404, 'ADMISSION_NOT_FOUND');

    const reservationExpiresAt = await redis.get(`admission_reservation:${admissionId}`);
    const assignment = admission.seatAssignments[0] ?? null;
    const seat = assignment?.seat ?? null;
    const room = seat?.room ?? null;

    const totalDue = admission.feeObligations.reduce(
      (s: number, o: any) =>
        s + (!['PAID', 'WAIVED', 'CANCELLED'].includes(o.status) ? o.amount_due - o.amount_paid : 0),
      0
    );
    const totalPaid = admission.payments
      .filter((p: any) => p.status === 'SUCCESS')
      .reduce((s: number, p: any) => s + p.amount, 0);

    return ok(
      res,
      {
        admissionId: admission.admission_id,
        studentId: admission.student_id,
        student: admission.student,
        seat: seat
          ? {
              id: seat.seat_id,
              number: seat.seat_number,
              roomId: room?.room_id ?? null,
              roomNumber: room?.name ?? null,
              floorNumber: floorNumber(room?.floor?.name),
              timeSlot: assignment?.timeSlot
                ? String(assignment.timeSlot.name).toLowerCase().includes('half')
                  ? 'half_day'
                  : 'full_day'
                : null,
            }
          : null,
        plan: (admission.feePlan?.billing_period ?? 'custom').toLowerCase(),
        planName: admission.feePlan?.name ?? null,
        startDate: istDateKey(new Date(admission.start_date)),
        endDate: istDateKey(new Date(admission.end_date)),
        fee: {
          planFee: admission.fee_snapshot,
          securityDeposit: 0,
          totalDue: round2(totalDue),
          totalPaid: round2(totalPaid),
          currency: 'INR',
        },
        status: admission.status,
        paymentStatus: totalDue <= 0.009 ? 'paid' : totalPaid > 0 ? 'partially_paid' : 'pending',
        obligations: admission.feeObligations.map((o: any) => ({
          id: o.obligation_id,
          billingPeriod: o.billing_period,
          dueDate: istDateKey(new Date(o.due_date)),
          amountDue: o.amount_due,
          amountPaid: o.amount_paid,
          status: o.status,
        })),
        reservationExpiresAt: reservationExpiresAt ?? null,
        createdAt: admission.createdAt,
        updatedAt: admission.updatedAt,
      },
      'Admission details retrieved'
    );
  } catch (err) {
    console.error('[ownerAdmission] getAdmissionDetails', err);
    return fail(res, 'Failed to fetch admission details', 500);
  }
};
