import { Request, Response } from 'express';
import { prisma, getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import { ok, fail } from '../utils/response';
import { studentTabQuerySchema } from '../validations/ownerStudentList.validation';
import {
  studentRequestListQuerySchema,
  approveRequestSchema,
  rejectRequestSchema,
  resolveRequestSchema,
} from '../validations/ownerStudentRequest.validation';

const RESERVATION_TTL_SEC = 1800;

function studentCodeOf(studentId: string): string {
  return `STU-${studentId.replace(/-/g, '').slice(0, 8).toUpperCase()}`;
}

function e164(mobile: string): string {
  if (!mobile) return mobile;
  if (mobile.startsWith('+')) return mobile;
  if (mobile.length === 10) return `+91${mobile}`;
  return mobile;
}

async function loadRequestOr404(prismaTenant: any, res: Response, requestId: string) {
  const request = await prismaTenant.studentRequest.findUnique({
    where: { request_id: requestId },
    include: {
      student: {
        select: {
          student_id: true,
          name: true,
          mobile: true,
          whatsapp_number: true,
          email: true,
          photo_url: true,
          status: true,
        },
      },
    },
  });
  if (!request) {
    fail(res, 'Request not found', 404, 'REQUEST_NOT_FOUND');
    return null;
  }
  return request;
}

function hubOf(tenantId: string, ownerName: string | null) {
  return { id: tenantId, name: ownerName ?? 'Library' };
}

// ---------------------------------------------------------------------------
// GET /owner/student-requests — list + summary counters + pagination
// ---------------------------------------------------------------------------
export const listStudentRequests = async (req: Request, res: Response) => {
  try {
    const parsed = studentRequestListQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Invalid filter', 400, 'INVALID_FILTER');
    }
    const q = parsed.data;
    const tenantId = req.tenantId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const owner = await prismaTenant.owner.findUnique({
      where: { tenant_id: tenantId },
      select: { name: true },
    });

    const all = await prismaTenant.studentRequest.findMany({
      include: {
        student: { select: { student_id: true, name: true, mobile: true } },
      },
      orderBy: { createdAt: 'desc' },
    });

    const summary = { pending: 0, approved: 0, rejected: 0, resolved: 0 };
    for (const r of all) {
      if (r.status in summary) summary[r.status as keyof typeof summary] += 1;
    }

    const filtered = all.filter((r: any) => {
      if (q.category && r.category !== q.category) return false;
      if (q.status !== 'all' && r.status !== q.status) return false;
      const s = (q.search ?? '').trim().toLowerCase();
      if (s) {
        const code = studentCodeOf(r.student_id).toLowerCase();
        const hit =
          String(r.title ?? '')
            .toLowerCase()
            .includes(s) ||
          String(r.student?.name ?? '')
            .toLowerCase()
            .includes(s) ||
          String(r.request_id).toLowerCase().includes(s) ||
          code.includes(s);
        if (!hit) return false;
      }
      return true;
    });

    filtered.sort((a, b) => {
      const dir = q.sortOrder === 'asc' ? 1 : -1;
      return (new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime()) * dir;
    });

    const totalRecords = filtered.length;
    const totalPages = Math.max(1, Math.ceil(totalRecords / q.limit));
    const start = (q.page - 1) * q.limit;
    const pageRows = filtered.slice(start, start + q.limit);

    return ok(
      res,
      {
        summary,
        requests: pageRows.map((r: any) => ({
          id: r.request_id,
          student: {
            id: r.student_id,
            studentCode: studentCodeOf(r.student_id),
            name: r.student?.name ?? null,
            phone: r.student?.mobile ? e164(r.student.mobile) : null,
          },
          hub: hubOf(tenantId, owner?.name ?? null),
          category: r.category,
          title: r.title,
          subtitle: null,
          description: r.description ?? null,
          seat: null,
          amount: null,
          currency: 'INR',
          status: r.status,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        })),
        pagination: { page: q.page, limit: q.limit, totalRecords, totalPages },
      },
      'Student requests retrieved successfully'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] listStudentRequests', err);
    return fail(res, 'Failed to fetch student requests', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/student-requests/{requestId} — full details
// ---------------------------------------------------------------------------
export const getStudentRequestDetails = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const requestId = req.params.requestId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const request = await loadRequestOr404(prismaTenant, res, requestId);
    if (!request) return;

    const owner = await prismaTenant.owner.findUnique({
      where: { tenant_id: tenantId },
      select: { name: true },
    });
    const activeAssignment = await prismaTenant.seatAssignment.findFirst({
      where: { student_id: request.student_id, status: 'ACTIVE' },
      include: { seat: { include: { room: { include: { floor: true } } } }, timeSlot: true },
      orderBy: { start_at: 'desc' },
    });
    const activeAdmission = await prismaTenant.admission.findFirst({
      where: { student_id: request.student_id, status: 'ACTIVE' },
      include: { feePlan: true },
      orderBy: { start_date: 'desc' },
    });

    const seat = activeAssignment?.seat ?? null;
    const room = seat?.room ?? null;

    return ok(
      res,
      {
        id: request.request_id,
        category: request.category,
        title: request.title,
        description: request.description ?? null,
        reason: request.reason ?? null,
        status: request.status,
        decisionReason: request.decision_reason ?? null,
        decidedBy: request.decided_by ?? null,
        decidedAt: request.decided_at ? request.decided_at.toISOString() : null,
        student: {
          id: request.student_id,
          studentCode: studentCodeOf(request.student_id),
          name: request.student?.name ?? null,
          phone: request.student?.mobile ? e164(request.student.mobile) : null,
          whatsapp: request.student?.whatsapp_number
            ? e164(request.student.whatsapp_number)
            : null,
          email: request.student?.email ?? null,
          photoUrl: request.student?.photo_url ?? null,
        },
        hub: hubOf(tenantId, owner?.name ?? null),
        currentSeat: seat
          ? {
              id: seat.seat_id,
              number: seat.seat_number,
              roomNumber: room?.name ?? null,
              floorNumber: room?.floor?.name ?? null,
              timeSlot: activeAssignment?.timeSlot
                ? String(activeAssignment.timeSlot.name).toLowerCase().includes('half')
                  ? 'half_day'
                  : 'full_day'
                : null,
            }
          : null,
        activeAdmission: activeAdmission
          ? {
              id: activeAdmission.admission_id,
              plan: (activeAdmission.feePlan?.billing_period ?? 'custom').toLowerCase(),
              planName: activeAdmission.feePlan?.name ?? null,
              validFrom: activeAdmission.start_date.toISOString().slice(0, 10),
              validUntil: activeAdmission.end_date.toISOString().slice(0, 10),
              status: activeAdmission.status,
            }
          : null,
        attachments: [],
        createdAt: request.createdAt,
        updatedAt: request.updatedAt,
      },
      'Request details retrieved'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] getStudentRequestDetails', err);
    return fail(res, 'Failed to fetch request details', 500);
  }
};

// ---------------------------------------------------------------------------
// POST /owner/student-requests/{requestId}/approve
// ---------------------------------------------------------------------------
export const approveStudentRequest = async (req: Request, res: Response) => {
  try {
    const parsed = approveRequestSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { notes, decision } = parsed.data;
    const tenantId = req.tenantId as string;
    const requestId = req.params.requestId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const request = await loadRequestOr404(prismaTenant, res, requestId);
    if (!request) return;
    if (request.status !== 'pending') {
      return fail(res, 'Request has already been decided', 409, 'REQUEST_ALREADY_DECIDED');
    }

    // Seat decision: re-check availability, reserve or transfer
    if (decision?.seatId) {
      const seat = await prismaTenant.seat.findFirst({
        where: { seat_id: decision.seatId, tenant_id: tenantId },
      });
      if (!seat) return fail(res, 'Seat not found', 404, 'SEAT_NOT_FOUND');
      if (seat.status !== 'ACTIVE') {
        return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
      }

      const heldBy = await redis.get(`seat_reservation:${decision.seatId}`);
      if (heldBy && heldBy !== `request:${requestId}`) {
        return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
      }

      const occupants = await prismaTenant.seatAssignment.findMany({
        where: { seat_id: decision.seatId, tenant_id: tenantId, status: 'ACTIVE' },
      });
      const conflict = occupants.some((o: any) => o.student_id !== request.student_id);
      if (conflict) {
        return fail(res, 'Seat is no longer available', 409, 'SEAT_NO_LONGER_AVAILABLE');
      }

      const activeAssignment = await prismaTenant.seatAssignment.findFirst({
        where: { student_id: request.student_id, status: 'ACTIVE' },
      });

      if (activeAssignment && activeAssignment.seat_id !== decision.seatId) {
        // Seat change: transfer inside one tenant transaction
        const now = new Date();
        await prisma.$transaction(async (tx) => {
          await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;
          await tx.seatAssignment.update({
            where: { assignment_id: activeAssignment.assignment_id },
            data: { status: 'TRANSFERRED', end_at: now },
          });
          await tx.seatAssignment.create({
            data: {
              tenant_id: tenantId,
              admission_id: activeAssignment.admission_id,
              student_id: request.student_id,
              seat_id: decision.seatId!,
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
              action: 'request_seat_change',
              metadata: {
                requestId,
                studentId: request.student_id,
                fromSeatId: activeAssignment.seat_id,
                toSeatId: decision.seatId,
              },
            },
          });
        }, { timeout: 30_000, maxWait: 10_000 });
      } else if (!activeAssignment) {
        // Seat booking: hold the seat for the subsequent admission flow
        await redis.set(
          `seat_reservation:${decision.seatId}`,
          `request:${requestId}`,
          'EX',
          RESERVATION_TTL_SEC
        );
      }
    }

    const decisionReason = notes ?? null;
    const updated = await prismaTenant.studentRequest.update({
      where: { request_id: requestId },
      data: {
        status: 'approved',
        decision_reason: decisionReason,
        decided_by: actorId,
        decided_at: new Date(),
      },
    });

    await prismaTenant.activityLog.create({
      data: {
        tenant_id: tenantId,
        actor_id: actorId,
        role,
        action: 'student_request_approved',
        metadata: {
          requestId,
          studentId: request.student_id,
          category: request.category,
          decision: decision ?? null,
          notes: notes ?? null,
        },
      },
    });

    return ok(
      res,
      {
        requestId: updated.request_id,
        status: updated.status,
        decidedAt: updated.decided_at?.toISOString() ?? null,
        seatReserved: !!decision?.seatId,
      },
      'Request approved'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] approveStudentRequest', err);
    return fail(res, 'Failed to approve request', 500);
  }
};

// ---------------------------------------------------------------------------
// POST /owner/student-requests/{requestId}/reject
// ---------------------------------------------------------------------------
export const rejectStudentRequest = async (req: Request, res: Response) => {
  try {
    const parsed = rejectRequestSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { reason, notes } = parsed.data;
    const tenantId = req.tenantId as string;
    const requestId = req.params.requestId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const request = await loadRequestOr404(prismaTenant, res, requestId);
    if (!request) return;
    if (request.status !== 'pending') {
      return fail(res, 'Request has already been decided', 409, 'REQUEST_ALREADY_DECIDED');
    }
    // Reason is required for seat booking / seat change / renewal decisions
    if (['seat_booking', 'seat_change', 'membership_renewal'].includes(request.category) && reason.length < 3) {
      return fail(res, 'A rejection reason is required', 422, 'REASON_REQUIRED');
    }

    const decisionReason = notes ? `${reason} — ${notes}` : reason;
    const updated = await prismaTenant.studentRequest.update({
      where: { request_id: requestId },
      data: {
        status: 'rejected',
        decision_reason: decisionReason,
        decided_by: actorId,
        decided_at: new Date(),
      },
    });

    await prismaTenant.activityLog.create({
      data: {
        tenant_id: tenantId,
        actor_id: actorId,
        role,
        action: 'student_request_rejected',
        metadata: { requestId, studentId: request.student_id, category: request.category, reason, notes: notes ?? null },
      },
    });

    return ok(
      res,
      {
        requestId: updated.request_id,
        status: updated.status,
        decidedAt: updated.decided_at?.toISOString() ?? null,
        reason,
      },
      'Request rejected'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] rejectStudentRequest', err);
    return fail(res, 'Failed to reject request', 500);
  }
};

// ---------------------------------------------------------------------------
// POST /owner/student-requests/{requestId}/resolve
// ---------------------------------------------------------------------------
export const resolveStudentRequest = async (req: Request, res: Response) => {
  try {
    const parsed = resolveRequestSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { resolution, notes } = parsed.data;
    const tenantId = req.tenantId as string;
    const requestId = req.params.requestId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const request = await loadRequestOr404(prismaTenant, res, requestId);
    if (!request) return;
    if (request.category !== 'support_issue') {
      return fail(res, 'Resolve is only available for support issues', 409, 'WRONG_CATEGORY');
    }
    if (request.status !== 'pending') {
      return fail(res, 'Request has already been decided', 409, 'REQUEST_ALREADY_DECIDED');
    }

    const decisionReason = notes ? `${resolution} — ${notes}` : resolution;
    const updated = await prismaTenant.studentRequest.update({
      where: { request_id: requestId },
      data: {
        status: 'resolved',
        decision_reason: decisionReason,
        decided_by: actorId,
        decided_at: new Date(),
      },
    });

    await prismaTenant.activityLog.create({
      data: {
        tenant_id: tenantId,
        actor_id: actorId,
        role,
        action: 'student_request_resolved',
        metadata: { requestId, studentId: request.student_id, resolution, notes: notes ?? null },
      },
    });

    return ok(
      res,
      {
        requestId: updated.request_id,
        status: updated.status,
        decidedAt: updated.decided_at?.toISOString() ?? null,
        resolution,
      },
      'Support issue resolved'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] resolveStudentRequest', err);
    return fail(res, 'Failed to resolve request', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/student-requests/{requestId}/history
// ---------------------------------------------------------------------------
export const getStudentRequestHistory = async (req: Request, res: Response) => {
  try {
    const parsed = studentTabQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, 'Invalid pagination', 400, 'VALIDATION_FAILED');
    }
    const { page, limit } = parsed.data;
    const tenantId = req.tenantId as string;
    const requestId = req.params.requestId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const request = await loadRequestOr404(prismaTenant, res, requestId);
    if (!request) return;

    type Event = {
      id: string;
      type: string;
      title: string;
      description: string | null;
      actor: { id: string | null; name: string | null; role: string };
      occurredAt: string;
      metadata: Record<string, unknown>;
    };

    const events: Event[] = [];

    events.push({
      id: `submitted_${request.request_id}`,
      type: 'submitted',
      title: 'Request submitted',
      description: request.title,
      actor: { id: request.student_id, name: request.student?.name ?? null, role: 'student' },
      occurredAt: new Date(request.createdAt).toISOString(),
      metadata: { category: request.category },
    });

    if (request.decided_at) {
      const title =
        request.status === 'approved'
          ? 'Request approved'
          : request.status === 'rejected'
            ? 'Request rejected'
            : 'Support issue resolved';
      events.push({
        id: `decided_${request.request_id}`,
        type: request.status,
        title,
        description: request.decision_reason ?? null,
        actor: { id: request.decided_by, name: null, role: 'owner' },
        occurredAt: new Date(request.decided_at).toISOString(),
        metadata: { decisionReason: request.decision_reason ?? null },
      });
    }

    const logs = await prismaTenant.activityLog.findMany({
      where: { metadata: { path: ['requestId'], equals: requestId } },
      orderBy: { timestamp: 'asc' },
      take: 100,
    });
    for (const log of logs) {
      events.push({
        id: log.log_id,
        type: log.action,
        title: String(log.action)
          .replace(/^student_request_/, '')
          .replace(/_/g, ' '),
        description: null,
        actor: { id: log.actor_id, name: null, role: String(log.role).toLowerCase() },
        occurredAt: new Date(log.timestamp).toISOString(),
        metadata: ((log.metadata ?? {}) as Record<string, unknown>),
      });
    }

    events.sort((a, b) => Date.parse(b.occurredAt) - Date.parse(a.occurredAt));

    const totalRecords = events.length;
    const totalPages = Math.max(1, Math.ceil(totalRecords / limit));
    const start = (page - 1) * limit;

    return ok(
      res,
      {
        events: events.slice(start, start + limit),
        pagination: { page, limit, totalRecords, totalPages },
      },
      'Request history retrieved'
    );
  } catch (err) {
    console.error('[ownerStudentRequest] getStudentRequestHistory', err);
    return fail(res, 'Failed to fetch request history', 500);
  }
};
