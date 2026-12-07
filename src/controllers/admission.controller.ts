import { Request, Response } from 'express';
import { randomUUID } from 'crypto';
import { prisma, getTenantPrisma } from '../config/prisma';
import {
  createAdmissionSchema,
  submitAdmissionPaymentSchema,
  cancelAdmissionSchema,
} from '../validations/admission.validation';
import { ok, fail, FieldError } from '../utils/response';
import { parseDateOnlyIST, isoDateIST } from '../utils/period';
import {
  computeSeatAvailability,
  resolveSessionSlots,
  computePlanFees,
  calcEndDate,
  acquireSeatHold,
  setSeatHold,
  delSeatHold,
  assignmentSession,
  SessionKey,
} from './admissionFlow.controller';

function zodFieldErrors(error: any): FieldError[] {
  return (error.issues || []).map((i: any) => ({
    field: i.path.join('.'),
    message: i.message,
  }));
}

type ParsedCreate = ReturnType<typeof createAdmissionSchema.parse>;

// ---------------------------------------------------------------------------
// API 7 — POST /admissions : hold seat + authoritative payment summary
// ---------------------------------------------------------------------------

export const createAdmission = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const actorId = req.user?.sub as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const parsed = createAdmissionSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_ERROR', zodFieldErrors(parsed.error));
    }
    const data: ParsedCreate = parsed.data;
    const { studentId, libraryId, floorId, roomId, seatId, membershipPlanId, timeSlot, session, startDate } = data;

    // --- entity existence / hierarchy ---
    const student = await prismaTenant.student.findUnique({
      where: { student_id: studentId },
      include: { admissions: { where: { status: 'ACTIVE' }, select: { admission_id: true } } },
    });
    if (!student) return fail(res, 'Student not found', 404, 'STUDENT_NOT_FOUND');
    if (student.status !== 'active') {
      return fail(res, 'Student is not eligible for admission', 422, 'BUSINESS_RULE_VIOLATION');
    }
    if (student.admissions.length > 0) {
      return fail(res, 'Student already has an active admission', 422, 'BUSINESS_RULE_VIOLATION');
    }

    const library = await prismaTenant.library.findUnique({ where: { library_id: libraryId } });
    if (!library) return fail(res, 'Library not found', 404, 'LIBRARY_NOT_FOUND');

    const floor = await prismaTenant.floor.findUnique({ where: { floor_id: floorId } });
    if (!floor || floor.library_id !== libraryId) return fail(res, 'Floor not found', 404, 'FLOOR_NOT_FOUND');

    const room = await prismaTenant.readingRoom.findUnique({
      where: { room_id: roomId },
      include: { floor: true, roomType: true },
    });
    if (!room || room.library_id !== libraryId || room.floor_id !== floorId) {
      return fail(res, 'Room not found', 404, 'ROOM_NOT_FOUND');
    }

    const seat = await prismaTenant.seat.findUnique({ where: { seat_id: seatId } });
    if (!seat || seat.room_id !== roomId) return fail(res, 'Seat not found', 404, 'SEAT_NOT_FOUND');

    const plan = await prismaTenant.feePlan.findUnique({
      where: { plan_id: membershipPlanId },
      include: { roomType: true },
    });
    if (!plan || plan.library_id !== libraryId) return fail(res, 'Membership plan not found', 404, 'PLAN_NOT_FOUND');
    if (plan.status !== 'active') {
      return fail(res, 'Membership plan is not active', 422, 'BUSINESS_RULE_VIOLATION');
    }
    if (plan.room_type_id && plan.room_type_id !== room.room_type_id) {
      return fail(res, 'Membership plan does not match the room type', 422, 'BUSINESS_RULE_VIOLATION');
    }
    if (plan.shift_type && plan.shift_type !== timeSlot) {
      return fail(res, 'Membership plan does not match the time slot', 422, 'BUSINESS_RULE_VIOLATION');
    }

    if (timeSlot === 'HALF_DAY' && !session) {
      return fail(res, 'session is required for HALF_DAY admissions', 422, 'BUSINESS_RULE_VIOLATION');
    }
    const requestedSession: SessionKey = timeSlot === 'FULL_DAY' ? 'FULL_DAY' : session!;

    // --- plan fees + dates (server-side) ---
    let pricing = null;
    try {
      pricing = await prismaTenant.roomTypePricing.findUnique({
        where: { library_id_room_type_id: { library_id: libraryId, room_type_id: room.room_type_id! } },
      });
    } catch {
      pricing = null;
    }
    const fees = computePlanFees(plan, timeSlot, pricing as any);
    const endDate = calcEndDate(startDate, fees.durationDays);

    const slots = await resolveSessionSlots(tenantId, libraryId);
    if (timeSlot === 'HALF_DAY' && !slots[session!]) {
      return fail(res, 'Configured time slot not found for this session', 422, 'BUSINESS_RULE_VIOLATION');
    }

    // --- availability recheck (server-side, prevents stale UI) ---
    if (seat.status !== 'ACTIVE') {
      return fail(res, 'The selected seat is not available.', 409, 'SEAT_NOT_AVAILABLE');
    }
    const availability = await computeSeatAvailability(tenantId, roomId, startDate, endDate);
    const av = availability.find((a) => a.seatId === seatId);
    if (!av) return fail(res, 'The selected seat is not available.', 409, 'SEAT_NOT_AVAILABLE');

    const blocked = (b: { fullDay: boolean; morning: boolean; evening: boolean }) =>
      timeSlot === 'FULL_DAY'
        ? b.fullDay || b.morning || b.evening
        : requestedSession === 'MORNING'
          ? b.morning
          : b.evening;
    if (blocked(av.active) || blocked(av.pending)) {
      return fail(res, 'The selected seat is not available.', 409, 'SEAT_NOT_AVAILABLE');
    }

    // --- atomic hold (NX) so two users cannot grab the same seat ---
    const holdId = `hold_${randomUUID()}`;
    const hold = await acquireSeatHold(seatId, {
      holdId,
      admissionId: '', // rebound after the admission row exists
      session: requestedSession,
    });
    if (!hold) return fail(res, 'The selected seat is not available.', 409, 'SEAT_NOT_AVAILABLE');

    try {
      const startDateObj = parseDateOnlyIST(startDate);
      const endDateObj = parseDateOnlyIST(endDate);

      // Use base prisma.$transaction + set_config (never $transaction on the
      // extended getTenantPrisma client — nested txs hit TX_TIMEOUT).
      const result = await prisma.$transaction(
        async (tx) => {
          await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;

          // in-tx recheck: concurrent PENDING/ACTIVE assignment for this seat
          const conflicting = await tx.seatAssignment.findFirst({
            where: {
              seat_id: seatId,
              status: { in: ['ACTIVE', 'PENDING'] },
              start_at: { lte: endDateObj },
              OR: [{ end_at: null }, { end_at: { gte: startDateObj } }],
            },
          });
          if (conflicting) throw { __conflict: true };

          const admission = await tx.admission.create({
            data: {
              tenant_id: tenantId,
              student_id: studentId,
              plan_id: membershipPlanId,
              start_date: startDateObj,
              end_date: endDateObj,
              fee_snapshot: fees.price,
              status: 'PENDING_PAYMENT',
              created_by: actorId,
            },
          });

          const assignment = await tx.seatAssignment.create({
            data: {
              tenant_id: tenantId,
              admission_id: admission.admission_id,
              student_id: studentId,
              seat_id: seatId,
              slot_id: timeSlot === 'FULL_DAY' ? slots.FULL_DAY?.slot_id || null : slots[session!]!.slot_id,
              start_at: startDateObj,
              end_at: endDateObj,
              status: 'PENDING',
              assigned_by: actorId,
            },
          });

          return { admission, assignment };
        },
        { timeout: 30_000, maxWait: 10_000 }
      );

      // bind hold to the admission now that it exists (plain SET overwrites NX)
      await setSeatHold(seatId, { holdId, admissionId: result.admission.admission_id, session: requestedSession });

      const firstInstallment = fees.firstInstallment;
      const previouslyPaid = 0;
      const availableAdvance = 0;
      const remainingMembershipFee = Math.max(fees.price - firstInstallment - previouslyPaid - availableAdvance, 0);

      return ok(
        res,
        {
          admissionId: result.admission.admission_id,
          admissionStatus: 'PENDING_PAYMENT',
          seatHold: {
            holdId,
            expiresAt: new Date(hold.expiresAt).toISOString(),
          },
          student: { studentId, studentName: student.name },
          allocation: {
            libraryId,
            floorId,
            floorName: floor.name,
            roomId,
            roomName: room.name || room.type,
            roomType: room.roomType?.name || null,
            seatId,
            seatNumber: seat.seat_number,
            timeSlot,
            session: timeSlot === 'FULL_DAY' ? null : session,
            startDate,
            endDate,
          },
          membership: {
            membershipPlanId,
            planName: plan.name,
            durationDays: fees.durationDays,
            totalMembershipPrice: fees.price,
            previouslyPaidMembershipFee: previouslyPaid,
            availableAdvanceCredit: availableAdvance,
            remainingMembershipFee,
          },
          paymentSummary: {
            currency: 'INR',
            totalMembershipPrice: fees.price,
            firstInstallment,
            securityDeposit: fees.securityDeposit,
            isDepositRefundable: fees.isDepositRefundable,
            advanceAmount: fees.advanceAmount,
            totalPayableNow: firstInstallment + fees.securityDeposit + fees.advanceAmount,
            remainingMembershipBalance: Math.max(fees.price - firstInstallment, 0),
          },
        },
        'Admission created, awaiting payment',
        201
      );
    } catch (err: any) {
      await delSeatHold(seatId); // release hold on failure
      if (err && err.__conflict) {
        return fail(res, 'The selected seat is not available.', 409, 'SEAT_NOT_AVAILABLE');
      }
      throw err;
    }
  } catch (error: any) {
    if (error instanceof Error && error.message === 'Validation failed') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_ERROR');
    }
    return fail(res, 'Failed to create admission', 500);
  }
};

// ---------------------------------------------------------------------------
// API 8 — POST /admissions/:id/payments (CASH now; ONLINE later)
// ---------------------------------------------------------------------------

const PAYMENT_STATUS_MAP: Record<string, string> = {
  INITIATED: 'INITIATED',
  PENDING: 'PENDING',
  SUCCESS: 'PAID',
  FAILED: 'FAILED',
  CANCELLED: 'CANCELLED',
  REFUNDED: 'REFUNDED',
};

async function generateReceiptNumber(tenantId: string): Promise<string> {
  const year = new Date().getFullYear();
  const prefix = `SL-${year}-`;
  const count = await prisma.payment.count({
    where: { receipt_number: { startsWith: prefix } },
  });
  return `${prefix}${String(count + 1).padStart(6, '0')}`;
}

export const submitAdmissionPayment = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const actorId = req.user?.sub as string;
    const admissionId = String(req.params.id);
    const prismaTenant = getTenantPrisma(tenantId);

    const parsed = submitAdmissionPaymentSchema.safeParse(req.body);
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_ERROR', zodFieldErrors(parsed.error));
    }
    const data = parsed.data;

    if (data.paymentMethod === 'ONLINE') {
      return fail(res, 'Online payment is not available yet', 400, 'ONLINE_PAYMENT_NOT_AVAILABLE');
    }

    const admission = await prismaTenant.admission.findUnique({
      where: { admission_id: admissionId },
      include: {
        student: true,
        feePlan: true,
        payments: true,
        seatAssignments: { select: { seat_id: true } },
      },
    });
    if (!admission) return fail(res, 'Admission not found', 404, 'ADMISSION_NOT_FOUND');
    const heldSeatId = admission.seatAssignments[0]?.seat_id || '';

    // idempotency — same key returns the same payment result (before status
    // checks so a replay after activation does not 409)
    if (data.idempotencyKey) {
      const existing = await prismaTenant.payment.findUnique({ where: { idempotency_key: data.idempotencyKey } });
      if (existing) {
        const alreadyPaid = admission.payments
          .filter((p) => p.status === 'SUCCESS')
          .reduce((s, p) => s + p.amount, 0);
        return ok(res, {
          paymentId: existing.payment_id,
          admissionId,
          paymentMethod: 'CASH',
          amountReceived: existing.amount,
          paymentStatus: alreadyPaid >= existing.amount ? 'PAID' : 'PARTIAL',
          admissionStatus: admission.status,
          receiptNumber: existing.receipt_number,
          remainingAmount: Math.max(0, 0),
          paidAt: existing.createdAt.toISOString(),
        }, 'Payment recorded');
      }
    }

    if (admission.status === 'ACTIVE') {
      return fail(res, 'Admission is already active', 409, 'ADMISSION_ALREADY_ACTIVE');
    }
    if (admission.status !== 'PENDING_PAYMENT') {
      return fail(res, 'Admission is not awaiting payment', 422, 'BUSINESS_RULE_VIOLATION');
    }

    // recompute due server-side
    let pricing = null;
    try {
      const assignment = await prismaTenant.seatAssignment.findFirst({
        where: { admission_id: admissionId },
        include: { seat: { include: { room: true } } },
      });
      if (assignment?.seat?.room?.room_type_id) {
        pricing = await prismaTenant.roomTypePricing.findUnique({
          where: {
            library_id_room_type_id: {
              library_id: assignment.seat.room.library_id,
              room_type_id: assignment.seat.room.room_type_id,
            },
          },
        });
      }
    } catch {
      pricing = null;
    }
    const shiftType = (admission.feePlan.shift_type as 'FULL_DAY' | 'HALF_DAY') || 'FULL_DAY';
    const fees = computePlanFees(admission.feePlan, shiftType, pricing as any);
    const dueTotal = fees.firstInstallment + fees.securityDeposit + fees.advanceAmount;
    const alreadyPaid = admission.payments
      .filter((p) => p.status === 'SUCCESS')
      .reduce((s, p) => s + p.amount, 0);
    const remainingDue = Math.max(dueTotal - alreadyPaid, 0);
    const amount = data.amountReceived!;

    if (amount > remainingDue + 0.001) {
      return fail(res, `Amount received exceeds the outstanding amount (${remainingDue})`, 400, 'VALIDATION_ERROR');
    }
    if (remainingDue <= 0) {
      return fail(res, 'No outstanding amount for this admission', 422, 'BUSINESS_RULE_VIOLATION');
    }

    const fullyPaid = amount >= remainingDue - 0.001;
    const receiptNumber = await generateReceiptNumber(tenantId);

    const result = await prisma.$transaction(
      async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;

        const payment = await tx.payment.create({
          data: {
            tenant_id: tenantId,
            student_id: admission.student_id,
            admission_id: admissionId,
            amount,
            currency: data.currency || 'INR',
            method: 'CASH',
            status: 'SUCCESS',
            idempotency_key: data.idempotencyKey || null,
            receipt_number: receiptNumber,
            created_by: actorId,
          },
        });

        let updatedAdmissionStatus: string = admission.status;
        if (fullyPaid) {
          const updated = await tx.admission.update({
            where: { admission_id: admissionId },
            data: { status: 'ACTIVE' },
          });
          updatedAdmissionStatus = updated.status;
          await tx.seatAssignment.updateMany({
            where: { admission_id: admissionId, status: 'PENDING' },
            data: { status: 'ACTIVE' },
          });
        }

        return { payment, updatedAdmissionStatus };
      },
      { timeout: 30_000, maxWait: 10_000 }
    );

    if (fullyPaid && heldSeatId) {
      await delSeatHold(heldSeatId);
    }

    const remainingAfter = fullyPaid ? 0 : Math.max(remainingDue - amount, 0);

    return ok(
      res,
      {
        paymentId: result.payment.payment_id,
        admissionId,
        paymentMethod: 'CASH',
        amountReceived: amount,
        paymentStatus: fullyPaid ? 'PAID' : 'PARTIAL',
        admissionStatus: result.updatedAdmissionStatus,
        receiptNumber,
        remainingAmount: remainingAfter,
        paidAt: result.payment.createdAt.toISOString(),
      },
      fullyPaid ? 'Payment recorded, admission activated' : 'Partial payment recorded',
      201
    );
  } catch (error: any) {
    if (error && error.code === 'P2002') {
      // unique constraint race (receipt sequence / idempotency key)
      return fail(res, 'Duplicate payment request', 409, 'DUPLICATE_PAYMENT');
    }
    return fail(res, 'Failed to record payment', 500);
  }
};

// ---------------------------------------------------------------------------
// API 9 — GET /admissions/:id : authoritative admission + payment result
// ---------------------------------------------------------------------------

export const getAdmissionById = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const admissionId = String(req.params.id);
    const prismaTenant = getTenantPrisma(tenantId);

    const admission = await prismaTenant.admission.findUnique({
      where: { admission_id: admissionId },
      include: {
        student: { select: { student_id: true, name: true } },
        feePlan: true,
        payments: { orderBy: { createdAt: 'desc' } },
        seatAssignments: {
          include: {
            seat: { include: { room: { include: { floor: true, roomType: true, library: true } } } },
            timeSlot: true,
          },
        },
      },
    });
    if (!admission) return fail(res, 'Admission not found', 404, 'ADMISSION_NOT_FOUND');

    const assignment = admission.seatAssignments[0] || null;
    const room = assignment?.seat?.room || null;
    const session: SessionKey = assignment ? assignmentSession(assignment.timeSlot) : 'FULL_DAY';

    // due recomputed server-side
    let pricing = null;
    try {
      if (room?.room_type_id) {
        pricing = await prismaTenant.roomTypePricing.findUnique({
          where: {
            library_id_room_type_id: { library_id: room.library_id, room_type_id: room.room_type_id },
          },
        });
      }
    } catch {
      pricing = null;
    }
    const shiftType = (admission.feePlan.shift_type as 'FULL_DAY' | 'HALF_DAY') || 'FULL_DAY';
    const fees = computePlanFees(admission.feePlan, shiftType, pricing as any);
    const dueTotal = fees.firstInstallment + fees.securityDeposit + fees.advanceAmount;
    const paid = admission.payments.filter((p) => p.status === 'SUCCESS').reduce((s, p) => s + p.amount, 0);

    const latest = admission.payments[0] || null;
    const payment = latest
      ? {
          paymentId: latest.payment_id,
          paymentMethod: latest.method === 'ONLINE_GATEWAY' ? 'ONLINE' : latest.method,
          paymentStatus: PAYMENT_STATUS_MAP[latest.status] || latest.status,
          amountReceived: latest.amount,
          remainingAmount: Math.max(dueTotal - paid, 0),
          receiptNumber: latest.receipt_number,
          paidAt: latest.createdAt.toISOString(),
        }
      : null;

    return ok(res, {
      admissionId: admission.admission_id,
      admissionStatus: admission.status,
      studentId: admission.student_id,
      studentName: admission.student?.name || '',
      libraryName: room?.library?.name || null,
      floorName: room?.floor?.name || null,
      roomName: room ? room.name || room.type : null,
      roomType: room?.roomType?.name || null,
      seatNumber: assignment?.seat?.seat_number || null,
      timeSlot: session === 'FULL_DAY' ? 'FULL_DAY' : 'HALF_DAY',
      session: session === 'FULL_DAY' ? null : session,
      membershipPlanName: admission.feePlan?.name || null,
      startDate: isoDateIST(admission.start_date),
      endDate: isoDateIST(admission.end_date),
      payment,
    });
  } catch (error) {
    return fail(res, 'Failed to fetch admission', 500);
  }
};

// ---------------------------------------------------------------------------
// Existing — cancel an ACTIVE admission
// ---------------------------------------------------------------------------

export const cancelAdmission = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const admissionId = String(req.params.id);
    const actorId = req.user?.sub as string;

    const { cancellation_reason } = cancelAdmissionSchema.parse(req.body);

    const result = await prisma.$transaction(
      async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;
        const admission = await tx.admission.findUnique({
          where: { admission_id: admissionId },
        });
        if (!admission || admission.status !== 'ACTIVE') {
          throw new Error('Admission not found or already cancelled');
        }

        const cancelledAdmission = await tx.admission.update({
          where: { admission_id: admissionId },
          data: { status: 'CANCELLED', cancellation_reason, end_date: new Date() },
        });

        const activeAssignments = await tx.seatAssignment.findMany({
          where: { admission_id: admissionId, status: 'ACTIVE' },
        });

        for (const assignment of activeAssignments) {
          await tx.seatAssignment.update({
            where: { assignment_id: assignment.assignment_id },
            data: { status: 'CLOSED', end_at: new Date() },
          });
        }

        await tx.feeObligation.updateMany({
          where: { admission_id: admissionId, status: 'PENDING' },
          data: { status: 'CANCELLED' },
        });

        return { cancelledAdmission, closedAssignmentsCount: activeAssignments.length };
      },
      { timeout: 30_000, maxWait: 10_000 }
    );

    res.json({ message: 'Admission cancelled successfully', data: result });
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return res.status(400).json({ error: 'Validation failed', details: error.issues });
    }
    if (error.message) {
      return res.status(400).json({ error: error.message });
    }
    res.status(500).json({ error: 'Failed to cancel admission' });
  }
};
