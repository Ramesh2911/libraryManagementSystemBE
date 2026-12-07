import { Request, Response } from 'express';
import { getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import { ok, fail, FieldError } from '../utils/response';
import { parseDateOnlyIST, isoDateIST } from '../utils/period';
import {
  seatAvailabilityQuerySchema,
  membershipPlansQuerySchema,
} from '../validations/admission.validation';

function zodFieldErrors(error: any): FieldError[] {
  return (error.issues || []).map((i: any) => ({
    field: i.path.join('.'),
    message: i.message,
  }));
}

// ---------------------------------------------------------------------------
// Shared helpers (also used by admission.controller for API 7/8/9)
// ---------------------------------------------------------------------------

export type SessionKey = 'FULL_DAY' | 'MORNING' | 'EVENING';

export const HOLD_TTL_SECONDS = 30 * 60; // seat hold while payment is in progress

export interface SessionSlots {
  FULL_DAY?: { slot_id: string; start_time: string; end_time: string };
  MORNING?: { slot_id: string; start_time: string; end_time: string };
  EVENING?: { slot_id: string; start_time: string; end_time: string };
}

/** Classify a time slot into FULL_DAY / MORNING / EVENING (code column, name fallback). */
export function classifySlot(slot: { code?: string | null; name: string }): SessionKey | null {
  if (slot.code === 'FULL_DAY' || slot.code === 'MORNING' || slot.code === 'EVENING') {
    return slot.code;
  }
  const n = (slot.name || '').toLowerCase();
  if (n.includes('full')) return 'FULL_DAY';
  if (n.includes('morning')) return 'MORNING';
  if (n.includes('evening')) return 'EVENING';
  return null;
}

/** Resolve the library's session time slots (code column with name fallback). */
export async function resolveSessionSlots(
  tenantId: string,
  libraryId: string
): Promise<SessionSlots> {
  const prismaTenant = getTenantPrisma(tenantId);
  const slots = await prismaTenant.timeSlot.findMany({
    where: { library_id: libraryId, status: 'active' },
  });
  const out: SessionSlots = {};
  for (const s of slots) {
    const key = classifySlot(s);
    if (key && !out[key]) {
      out[key] = { slot_id: s.slot_id, start_time: s.start_time, end_time: s.end_time };
    }
  }
  return out;
}

/** Which session does an assignment (slot_id null = legacy full day) block? */
export function assignmentSession(
  slot: { code?: string | null; name: string } | null | undefined
): SessionKey {
  if (!slot) return 'FULL_DAY';
  return classifySlot(slot) ?? 'FULL_DAY';
}

function blocksFor(session: SessionKey): Record<SessionKey, boolean> {
  if (session === 'FULL_DAY') return { FULL_DAY: true, MORNING: true, EVENING: true };
  if (session === 'MORNING') return { FULL_DAY: true, MORNING: true, EVENING: false };
  return { FULL_DAY: true, MORNING: false, EVENING: true };
}

// --- Redis seat holds -------------------------------------------------------

export interface SeatHold {
  holdId: string;
  admissionId: string;
  session: SessionKey;
  expiresAt: number; // epoch ms
}

const holdKey = (seatId: string) => `admission:hold:${seatId}`;

export async function getSeatHold(seatId: string): Promise<SeatHold | null> {
  try {
    const raw = await redis.get(holdKey(seatId));
    if (!raw) return null;
    const hold = JSON.parse(raw) as SeatHold;
    if (hold.expiresAt < Date.now()) {
      await redis.del(holdKey(seatId));
      return null;
    }
    return hold;
  } catch {
    return null;
  }
}

export async function setSeatHold(seatId: string, hold: Omit<SeatHold, 'expiresAt'>): Promise<SeatHold> {
  const full: SeatHold = { ...hold, expiresAt: Date.now() + HOLD_TTL_SECONDS * 1000 };
  await redis.set(holdKey(seatId), JSON.stringify(full), 'EX', HOLD_TTL_SECONDS);
  return full;
}

/** Atomically acquire a hold (NX) — returns null if another hold already exists. */
export async function acquireSeatHold(seatId: string, hold: Omit<SeatHold, 'expiresAt'>): Promise<SeatHold | null> {
  const full: SeatHold = { ...hold, expiresAt: Date.now() + HOLD_TTL_SECONDS * 1000 };
  try {
    const res = await redis.set(holdKey(seatId), JSON.stringify(full), 'EX', HOLD_TTL_SECONDS, 'NX');
    return res === 'OK' ? full : null;
  } catch {
    // redis unavailable — fail open so admissions are not blocked by cache infra
    return full;
  }
}

export async function delSeatHold(seatId: string): Promise<void> {
  try {
    await redis.del(holdKey(seatId));
  } catch {
    /* ignore */
  }
}

// --- Availability engine ----------------------------------------------------

export interface BlockFlags {
  fullDay: boolean;
  morning: boolean;
  evening: boolean;
}

export interface SeatAvailability {
  seatId: string;
  seatNumber: string;
  seatStatus: string; // ACTIVE / MAINTENANCE / INACTIVE
  active: BlockFlags;
  pending: BlockFlags;
  hasFullDayActive: boolean; // direct full-day assignment
  assignments: Array<{
    assignmentId: string;
    status: string; // ACTIVE / PENDING
    studentId: string;
    studentName: string;
    session: SessionKey;
    slot: { start_time: string; end_time: string } | null;
    startAt: Date;
    endAt: Date | null;
    admissionId: string;
    planName: string | null;
  }>;
}

const emptyBlocks = (): BlockFlags => ({ fullDay: false, morning: false, evening: false });

/**
 * Compute per-seat availability for a room over [startDate, endDate].
 * ACTIVE assignments + live Redis holds block sessions; PENDING assignments
 * are stale when their hold is gone (lazy cleanup by the caller).
 */
export async function computeSeatAvailability(
  tenantId: string,
  roomId: string,
  startDate: string,
  endDate: string
): Promise<SeatAvailability[]> {
  const prismaTenant = getTenantPrisma(tenantId);
  const rangeStart = parseDateOnlyIST(startDate);
  const rangeEnd = parseDateOnlyIST(endDate);

  const seats = await prismaTenant.seat.findMany({
    where: { room_id: roomId },
    orderBy: { seat_number: 'asc' },
  });

  const assignments = await prismaTenant.seatAssignment.findMany({
    where: {
      seat_id: { in: seats.map((s) => s.seat_id) },
      status: { in: ['ACTIVE', 'PENDING'] },
      start_at: { lte: rangeEnd },
      OR: [{ end_at: null }, { end_at: { gte: rangeStart } }],
    },
    include: {
      student: { select: { student_id: true, name: true } },
      timeSlot: true,
      admission: { include: { feePlan: { select: { name: true } } } },
    },
  });

  // stale PENDING assignments (hold expired / redis lost) -> close lazily
  const pendingSeatIds = [
    ...new Set(assignments.filter((a) => a.status === 'PENDING').map((a) => a.seat_id)),
  ];
  const holds = new Map<string, SeatHold>();
  for (const seatId of pendingSeatIds) {
    const hold = await getSeatHold(seatId);
    if (hold) holds.set(seatId, hold);
  }

  const result: SeatAvailability[] = [];
  for (const seat of seats) {
    const active = emptyBlocks();
    const pending = emptyBlocks();
    let hasFullDayActive = false;
    const list: SeatAvailability['assignments'] = [];

    for (const a of assignments.filter((x) => x.seat_id === seat.seat_id)) {
      const session = assignmentSession(a.timeSlot);
      const isPending = a.status === 'PENDING' && !holds.has(seat.seat_id);
      if (a.status === 'PENDING' && isPending) {
        // stale pending assignment — close it, seat stays free
        await prismaTenant.seatAssignment
          .update({ where: { assignment_id: a.assignment_id }, data: { status: 'CLOSED', end_at: new Date() } })
          .catch(() => undefined);
        continue;
      }
      const target = isPending ? pending : active;
      const b = blocksFor(session);
      target.fullDay = target.fullDay || b.FULL_DAY;
      target.morning = target.morning || b.MORNING;
      target.evening = target.evening || b.EVENING;
      if (!isPending && session === 'FULL_DAY') hasFullDayActive = true;
      list.push({
        assignmentId: a.assignment_id,
        status: a.status,
        studentId: a.student_id,
        studentName: a.student?.name || '',
        session,
        slot: a.timeSlot ? { start_time: a.timeSlot.start_time, end_time: a.timeSlot.end_time } : null,
        startAt: a.start_at,
        endAt: a.end_at,
        admissionId: a.admission_id,
        planName: a.admission?.feePlan?.name || null,
      });
    }

    // live redis hold (even if no PENDING assignment row exists yet)
    const hold = holds.get(seat.seat_id) || (await getSeatHold(seat.seat_id));
    if (hold) {
      const b = blocksFor(hold.session);
      pending.fullDay = pending.fullDay || b.FULL_DAY;
      pending.morning = pending.morning || b.MORNING;
      pending.evening = pending.evening || b.EVENING;
    }

    result.push({
      seatId: seat.seat_id,
      seatNumber: seat.seat_number,
      seatStatus: seat.status,
      active,
      pending,
      hasFullDayActive,
      assignments: list,
    });
  }
  return result;
}

export interface DerivedSeatState {
  status: 'AVAILABLE' | 'PARTIALLY_OCCUPIED' | 'OCCUPIED' | 'PENDING';
  canSelect: boolean;
}

export function deriveSeatState(av: SeatAvailability): DerivedSeatState {
  if (av.seatStatus !== 'ACTIVE') return { status: 'OCCUPIED', canSelect: false };
  if (av.pending.fullDay || av.pending.morning || av.pending.evening) {
    return { status: 'PENDING', canSelect: false };
  }
  if (av.active.fullDay && av.active.morning && av.active.evening) {
    return { status: 'OCCUPIED', canSelect: false };
  }
  if (av.active.morning || av.active.evening) {
    return { status: 'PARTIALLY_OCCUPIED', canSelect: true };
  }
  return { status: 'AVAILABLE', canSelect: true };
}

function sessionStatus(
  av: SeatAvailability,
  session: SessionKey,
  directFullDay: boolean
): 'AVAILABLE' | 'BOOKED' | 'PENDING' | 'UNAVAILABLE' {
  const p = session === 'FULL_DAY' ? av.pending.fullDay : av.pending[session === 'MORNING' ? 'morning' : 'evening'];
  if (session === 'FULL_DAY' && (av.pending.fullDay || av.pending.morning || av.pending.evening)) return 'PENDING';
  if (p) return 'PENDING';
  if (session === 'FULL_DAY') {
    if (directFullDay || av.hasFullDayActive) return 'BOOKED';
    if (av.active.fullDay) return 'UNAVAILABLE';
    return 'AVAILABLE';
  }
  const a = session === 'MORNING' ? av.active.morning : av.active.evening;
  return a ? 'BOOKED' : 'AVAILABLE';
}

function toTimeSlotsPayload(av: SeatAvailability, slots: SessionSlots) {
  const booked = av.assignments.find((x) => x.status === 'ACTIVE');
  const mk = (session: SessionKey) => {
    const slot = session === 'FULL_DAY' ? undefined : session === 'MORNING' ? slots.MORNING : slots.EVENING;
    const status = sessionStatus(av, session, av.hasFullDayActive);
    const payload: Record<string, unknown> = {
      status,
      ...(slot ? { startTime: slot.start_time, endTime: slot.end_time } : {}),
    };
    if (status === 'BOOKED') {
      const b =
        av.assignments.find((x) => x.status === 'ACTIVE' && (session === 'FULL_DAY' ? x.session === 'FULL_DAY' : x.session === session)) ||
        booked;
      if (b) {
        payload.bookingId = b.assignmentId;
        payload.studentName = b.studentName;
        if (b.slot) {
          payload.startTime = b.slot.start_time;
          payload.endTime = b.slot.end_time;
        }
      }
    }
    return payload;
  };
  return {
    fullDay: mk('FULL_DAY'),
    halfDay: {
      morning: mk('MORNING'),
      evening: mk('EVENING'),
    },
  };
}

// --- Membership plan fee context (API 6 + 7 + 8 share this) -----------------

const BILLING_PERIOD_DAYS: Record<string, number> = {
  MONTHLY: 30,
  QUARTERLY: 90,
  HALF_YEARLY: 180,
  YEARLY: 365,
};

const DURATION_LABELS: Record<string, string> = {
  MONTHLY: 'Monthly (1 Month)',
  QUARTERLY: 'Quarterly (3 Months)',
  HALF_YEARLY: 'Half Yearly (6 Months)',
  YEARLY: 'Yearly (12 Months)',
};

export interface PlanFees {
  durationDays: number;
  durationLabel: string;
  price: number;
  firstInstallment: number;
  registrationFee: number;
  securityDeposit: number;
  isDepositRefundable: boolean;
  advanceAmount: number;
}

type FeePlanLike = {
  amount: number;
  billing_period: string;
  admission_fee: number;
  room_type_id: string | null;
  shift_type: string | null;
  duration_days: number | null;
  security_deposit: number | null;
  deposit_refundable: boolean;
  advance_amount: number | null;
  first_installment: number | null;
  name: string;
};

type PricingLike = {
  full_day_security_deposit: number;
  full_day_advance_amount: number;
  half_day_enabled: boolean;
  half_day_security_deposit: number | null;
  half_day_advance_amount: number | null;
} | null;

export function planDurationDays(plan: FeePlanLike): number {
  if (plan.duration_days && plan.duration_days > 0) return plan.duration_days;
  return BILLING_PERIOD_DAYS[plan.billing_period] ?? 30;
}

export function computePlanFees(plan: FeePlanLike, shiftType: 'FULL_DAY' | 'HALF_DAY', pricing: PricingLike): PlanFees {
  const durationDays = planDurationDays(plan);
  const durationLabel = DURATION_LABELS[plan.billing_period] || `${durationDays} Days`;

  let securityDeposit = plan.security_deposit;
  if (securityDeposit === null || securityDeposit === undefined) {
    if (pricing) {
      securityDeposit =
        shiftType === 'HALF_DAY' && pricing.half_day_enabled
          ? pricing.half_day_security_deposit ?? pricing.full_day_security_deposit
          : pricing.full_day_security_deposit;
    } else {
      securityDeposit = 0;
    }
  }

  let advanceAmount = plan.advance_amount;
  if (advanceAmount === null || advanceAmount === undefined) {
    if (pricing) {
      advanceAmount =
        shiftType === 'HALF_DAY' && pricing.half_day_enabled
          ? pricing.half_day_advance_amount ?? pricing.full_day_advance_amount
          : pricing.full_day_advance_amount;
    } else {
      advanceAmount = 0;
    }
  }

  return {
    durationDays,
    durationLabel,
    price: plan.amount,
    firstInstallment: plan.first_installment ?? plan.amount, // default = full amount
    registrationFee: plan.admission_fee,
    securityDeposit,
    isDepositRefundable: plan.deposit_refundable,
    advanceAmount,
  };
}

/** endDate = startDate + durationDays - 1 (inclusive period, doc example 11-30 -> 12-29 for 30d). */
export function calcEndDate(startDate: string, durationDays: number): string {
  const start = parseDateOnlyIST(startDate);
  const end = new Date(start.getTime() + (durationDays - 1) * 86400000);
  return isoDateIST(end);
}

// ---------------------------------------------------------------------------
// API 1 — GET /libraries/:libraryId/floors
// ---------------------------------------------------------------------------

export const getFloorsForAdmission = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const prismaTenant = getTenantPrisma(tenantId);

    const library = await prismaTenant.library.findUnique({ where: { library_id: libraryId } });
    if (!library) return fail(res, 'Library not found', 404, 'LIBRARY_NOT_FOUND');

    const floors = await prismaTenant.floor.findMany({
      where: { library_id: libraryId, status: { not: 'deleted' } },
      orderBy: { createdAt: 'asc' },
    });

    return ok(res, {
      items: floors.map((f, idx) => ({
        floorId: f.floor_id,
        floorName: f.name,
        floorNumber: idx,
        status: f.status,
      })),
    });
  } catch (error) {
    return fail(res, 'Failed to fetch floors', 500);
  }
};

// ---------------------------------------------------------------------------
// API 2 — GET /libraries/:libraryId/floors/:floorId/room-types
// ---------------------------------------------------------------------------

export const getRoomTypesForFloor = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const floorId = String(req.params.floorId);
    const prismaTenant = getTenantPrisma(tenantId);

    const floor = await prismaTenant.floor.findUnique({ where: { floor_id: floorId } });
    if (!floor || floor.library_id !== libraryId) {
      return fail(res, 'Floor not found', 404, 'FLOOR_NOT_FOUND');
    }

    const rooms = await prismaTenant.readingRoom.findMany({
      where: { library_id: libraryId, floor_id: floorId, status: 'active' },
      include: { roomType: true },
    });

    const byType = new Map<string, { roomTypeId: string; roomType: string; displayName: string; roomsCount: number }>();
    for (const r of rooms) {
      if (!r.room_type_id || !r.roomType) continue;
      const cur = byType.get(r.room_type_id);
      if (cur) cur.roomsCount += 1;
      else {
        byType.set(r.room_type_id, {
          roomTypeId: r.room_type_id,
          roomType: r.roomType.name,
          displayName: r.roomType.name,
          roomsCount: 1,
        });
      }
    }

    return ok(res, { items: [...byType.values()] });
  } catch (error) {
    return fail(res, 'Failed to fetch room types', 500);
  }
};

// ---------------------------------------------------------------------------
// API 3 — GET /libraries/:libraryId/floors/:floorId/rooms?roomTypeId=
// ---------------------------------------------------------------------------

export const getRoomsForFloorAndType = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const floorId = String(req.params.floorId);
    const roomTypeId = req.query.roomTypeId as string | undefined;
    const prismaTenant = getTenantPrisma(tenantId);

    if (!roomTypeId) return fail(res, 'roomTypeId is required', 400, 'VALIDATION_ERROR');

    const floor = await prismaTenant.floor.findUnique({ where: { floor_id: floorId } });
    if (!floor || floor.library_id !== libraryId) {
      return fail(res, 'Floor not found', 404, 'FLOOR_NOT_FOUND');
    }

    const rooms = await prismaTenant.readingRoom.findMany({
      where: { library_id: libraryId, floor_id: floorId, room_type_id: roomTypeId, status: 'active' },
      include: { roomType: true, seats: { where: { status: 'ACTIVE' }, select: { seat_id: true } } },
      orderBy: { name: 'asc' },
    });

    return ok(res, {
      items: rooms.map((r) => ({
        roomId: r.room_id,
        roomName: r.name || r.type,
        roomNumber: r.name || r.type,
        roomTypeId: r.room_type_id,
        roomType: r.roomType?.name || null,
        totalSeats: r.seats.length,
      })),
    });
  } catch (error) {
    return fail(res, 'Failed to fetch rooms', 500);
  }
};

// ---------------------------------------------------------------------------
// API 4 — GET /libraries/:libraryId/rooms/:roomId/seat-chart?startDate&endDate
// ---------------------------------------------------------------------------

function parseRange(req: Request, res: Response): { startDate: string; endDate: string } | null {
  const parsed = seatAvailabilityQuerySchema.safeParse({
    startDate: req.query.startDate,
    endDate: req.query.endDate,
  });
  if (!parsed.success) {
    fail(res, 'Validation failed', 400, 'VALIDATION_ERROR', zodFieldErrors(parsed.error));
    return null;
  }
  const { startDate, endDate } = parsed.data;
  if (parseDateOnlyIST(startDate) > parseDateOnlyIST(endDate)) {
    fail(res, 'startDate must be on or before endDate', 400, 'VALIDATION_ERROR');
    return null;
  }
  return { startDate, endDate };
}

export const getSeatChart = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const roomId = String(req.params.roomId);
    const range = parseRange(req, res);
    if (!range) return;

    const prismaTenant = getTenantPrisma(tenantId);
    const room = await prismaTenant.readingRoom.findUnique({
      where: { room_id: roomId },
      include: { roomType: true },
    });
    if (!room || room.library_id !== libraryId) {
      return fail(res, 'Room not found', 404, 'ROOM_NOT_FOUND');
    }

    const slots = await resolveSessionSlots(tenantId, libraryId);
    const availability = await computeSeatAvailability(tenantId, roomId, range.startDate, range.endDate);

    return ok(res, {
      libraryId,
      floorId: room.floor_id,
      roomId,
      roomType: room.roomType?.name || null,
      totalSeats: availability.length,
      seats: availability.map((av) => {
        const state = deriveSeatState(av);
        return {
          seatId: av.seatId,
          seatNumber: av.seatNumber,
          status: state.status,
          canSelect: state.canSelect,
          timeSlots: toTimeSlotsPayload(av, slots),
        };
      }),
    });
  } catch (error) {
    return fail(res, 'Failed to fetch seat chart', 500);
  }
};

// ---------------------------------------------------------------------------
// API 5 — GET /libraries/:libraryId/seats/:seatId/details?startDate&endDate
// ---------------------------------------------------------------------------

export const getSeatDetails = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const seatId = String(req.params.seatId);
    const range = parseRange(req, res);
    if (!range) return;

    const prismaTenant = getTenantPrisma(tenantId);
    const seat = await prismaTenant.seat.findUnique({
      where: { seat_id: seatId },
      include: { room: { include: { roomType: true } } },
    });
    if (!seat || seat.room.library_id !== libraryId) {
      return fail(res, 'Seat not found', 404, 'SEAT_NOT_FOUND');
    }

    const slots = await resolveSessionSlots(tenantId, libraryId);
    const availability = await computeSeatAvailability(tenantId, seat.room_id, range.startDate, range.endDate);
    const av = availability.find((a) => a.seatId === seatId);
    if (!av) return fail(res, 'Seat not found', 404, 'SEAT_NOT_FOUND');

    const state = deriveSeatState(av);

    // payment status per admission (for booked sessions)
    const admissionIds = [...new Set(av.assignments.map((a) => a.admissionId))];
    const payments = admissionIds.length
      ? await prismaTenant.payment.findMany({
          where: { admission_id: { in: admissionIds } },
          orderBy: { createdAt: 'desc' },
        })
      : [];
    const paymentStatusOf = (admissionId: string): string => {
      const p = payments.find((x) => x.admission_id === admissionId);
      if (!p) return 'PENDING';
      return p.status === 'SUCCESS' ? 'PAID' : p.status;
    };

    const halfFree = (session: 'MORNING' | 'EVENING') => {
      const blocked = session === 'MORNING' ? av.active.morning || av.pending.morning : av.active.evening || av.pending.evening;
      return !blocked;
    };

    const availableSessions: Array<{ session: string; startTime: string; endTime: string }> = [];
    if (state.status !== 'PENDING' && state.status !== 'OCCUPIED') {
      if (halfFree('MORNING') && slots.MORNING) {
        availableSessions.push({ session: 'MORNING', startTime: slots.MORNING.start_time, endTime: slots.MORNING.end_time });
      }
      if (halfFree('EVENING') && slots.EVENING) {
        availableSessions.push({ session: 'EVENING', startTime: slots.EVENING.start_time, endTime: slots.EVENING.end_time });
      }
    }

    const bookings = av.assignments
      .filter((a) => a.status === 'ACTIVE' || a.status === 'PENDING')
      .map((a) => ({
        bookingId: a.assignmentId,
        studentId: a.studentId,
        studentName: a.studentName,
        membershipPlanName: a.planName,
        timeSlot: a.session === 'FULL_DAY' ? 'FULL_DAY' : 'HALF_DAY',
        session: a.session === 'FULL_DAY' ? null : a.session,
        startTime: a.slot?.start_time || null,
        endTime: a.slot?.end_time || null,
        startDate: isoDateIST(a.startAt),
        endDate: a.endAt ? isoDateIST(a.endAt) : null,
        bookingStatus: a.status === 'PENDING' ? 'PENDING' : 'ACTIVE',
        paymentStatus: paymentStatusOf(a.admissionId),
      }));

    return ok(res, {
      seatId: seat.seat_id,
      seatNumber: seat.seat_number,
      roomId: seat.room_id,
      roomName: seat.room.name || seat.room.type,
      floorId: seat.room.floor_id,
      roomType: seat.room.roomType?.name || null,
      overallStatus: state.status,
      bookings,
      availableSessions,
    });
  } catch (error) {
    return fail(res, 'Failed to fetch seat details', 500);
  }
};

// ---------------------------------------------------------------------------
// API 6 — GET /libraries/:libraryId/membership-plans?roomTypeId&shiftType
// ---------------------------------------------------------------------------

export const getMembershipPlans = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const libraryId = String(req.params.libraryId);
    const parsed = membershipPlansQuerySchema.safeParse({
      roomTypeId: req.query.roomTypeId,
      shiftType: req.query.shiftType,
      status: req.query.status,
    });
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_ERROR', zodFieldErrors(parsed.error));
    }
    const { roomTypeId, shiftType } = parsed.data;
    const prismaTenant = getTenantPrisma(tenantId);

    const roomType = await prismaTenant.roomType.findUnique({ where: { room_type_id: roomTypeId } });
    if (!roomType) return fail(res, 'Room type not found', 404, 'ROOM_TYPE_NOT_FOUND');

    let pricing = null;
    try {
      pricing = await prismaTenant.roomTypePricing.findUnique({
        where: { library_id_room_type_id: { library_id: libraryId, room_type_id: roomTypeId } },
      });
    } catch {
      pricing = null;
    }

    const plans = await prismaTenant.feePlan.findMany({
      where: {
        library_id: libraryId,
        status: 'active',
        // SINGLE_DAY plans are excluded implicitly: shiftType is FULL_DAY/HALF_DAY
        // and a plan must match it or be room/shift-agnostic (null).
        AND: [
          { OR: [{ room_type_id: roomTypeId }, { room_type_id: null }] },
          { OR: [{ shift_type: shiftType }, { shift_type: null }] },
        ],
      },
      include: { roomType: true },
      orderBy: { createdAt: 'asc' },
    });

    const items = plans.map((p) => {
      const fees = computePlanFees(p, shiftType, pricing as any);
      return {
        membershipPlanId: p.plan_id,
        name: p.name,
        description: null,
        durationLabel: fees.durationLabel,
        durationDays: fees.durationDays,
        price: fees.price,
        currency: 'INR',
        roomType: p.roomType?.name || roomType.name,
        shiftType: p.shift_type || shiftType,
        defaultFirstInstallment: fees.firstInstallment,
        registrationFee: fees.registrationFee,
        securityDeposit: fees.securityDeposit,
        isDepositRefundable: fees.isDepositRefundable,
        advanceAmount: fees.advanceAmount,
        benefits: [],
        status: 'ACTIVE',
      };
    });

    return ok(res, {
      libraryId,
      roomTypeId,
      roomType: roomType.name,
      shiftType,
      items,
    });
  } catch (error) {
    return fail(res, 'Failed to fetch membership plans', 500);
  }
};
