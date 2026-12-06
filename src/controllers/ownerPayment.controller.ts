import { Request, Response } from 'express';
import crypto from 'crypto';
import { prisma, getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import { ok, fail } from '../utils/response';
import { createPaymentIntentSchema, confirmPaymentSchema } from '../validations/ownerPayment.validation';

const RESERVATION_TTL_SEC = 1800;
const IDEM_TTL_SEC = 86400;

const PAYMENT_STATUS_DOC: Record<string, string> = {
  INITIATED: 'initiated',
  PENDING: 'pending',
  SUCCESS: 'paid',
  FAILED: 'failed',
  CANCELLED: 'cancelled',
  REFUNDED: 'refunded',
};

const ADMISSION_STATUS_DOC: Record<string, string> = {
  DRAFT: 'draft',
  PENDING_PAYMENT: 'awaiting_payment',
  ACTIVE: 'active',
  EXPIRING: 'expiring',
  EXPIRED: 'expired',
  CANCELLED: 'cancelled',
  COMPLETED: 'completed',
};

function receiptNumberFor(payment: { payment_id: string; createdAt: Date }): string {
  const year = new Date(payment.createdAt).getFullYear();
  return `SL-REC-${year}-${payment.payment_id.replace(/-/g, '').slice(0, 5).toUpperCase()}`;
}

function methodToDb(method: string): string {
  return method.toUpperCase();
}

function methodFromDb(method: string): string {
  return String(method ?? '').toLowerCase();
}

function round2(n: number): number {
  return Math.round(n * 100) / 100;
}

async function outstandingFor(tx: any, tenantId: string, admissionId: string) {
  const obligations = await tx.feeObligation.findMany({
    where: { tenant_id: tenantId, admission_id: admissionId },
    orderBy: { due_date: 'asc' },
  });
  const balance = obligations.reduce(
    (s: number, o: any) =>
      s + (!['PAID', 'WAIVED', 'CANCELLED'].includes(o.status) ? o.amount_due - o.amount_paid : 0),
    0
  );
  return { obligations, balance: round2(balance) };
}

// ---------------------------------------------------------------------------
// POST /owner/admissions/{admissionId}/payments — create payment intent
// ---------------------------------------------------------------------------
export const createAdmissionPayment = async (req: Request, res: Response) => {
  try {
    const parsed = createPaymentIntentSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { method, amount, notes } = parsed.data;
    const tenantId = req.tenantId as string;
    const admissionId = req.params.admissionId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const idemKey = req.headers['idempotency-key'];
    const idemRedisKey =
      typeof idemKey === 'string' && idemKey.trim()
        ? `idem_payment_intent:${tenantId}:${idemKey.trim()}`
        : null;
    if (idemRedisKey) {
      const cached = await redis.get(idemRedisKey);
      if (cached) {
        const stored = JSON.parse(cached);
        return res.status(stored.status).json(stored.body);
      }
    }

    const admission = await prismaTenant.admission.findFirst({
      where: { admission_id: admissionId, tenant_id: tenantId },
    });
    if (!admission) return fail(res, 'Admission not found', 404, 'ADMISSION_NOT_FOUND');
    if (admission.status === 'CANCELLED' || admission.status === 'EXPIRED') {
      return fail(res, 'Admission is not payable', 409, 'ADMISSION_NOT_PAYABLE');
    }

    const { balance } = await outstandingFor(prismaTenant, tenantId, admissionId);
    if (balance <= 0.009) {
      return fail(res, 'Admission has no outstanding balance', 409, 'ADMISSION_ALREADY_PAID');
    }
    if (round2(amount) > balance + 0.009) {
      return fail(res, 'Amount exceeds outstanding balance', 422, 'AMOUNT_EXCEEDS_OUTSTANDING');
    }

    const isOnline = ['upi', 'card', 'net_banking'].includes(method);
    const orderId = isOnline ? `order_${crypto.randomUUID()}` : null;
    const now = new Date();

    const payment = await prismaTenant.payment.create({
      data: {
        tenant_id: tenantId,
        student_id: admission.student_id,
        admission_id: admissionId,
        amount: round2(amount),
        currency: 'INR',
        method: methodToDb(method),
        provider: isOnline ? 'configured_gateway' : null,
        provider_payment_id: orderId,
        status: 'PENDING',
        idempotency_key: idemKey && typeof idemKey === 'string' ? idemKey.trim().slice(0, 120) : null,
        created_by: actorId,
      },
    });

    await prismaTenant.activityLog.create({
      data: {
        tenant_id: tenantId,
        actor_id: actorId,
        role,
        action: 'payment_initiated',
        metadata: { paymentId: payment.payment_id, admissionId, amount: payment.amount, method, notes: notes ?? null },
      },
    });

    const body = {
      success: true,
      statusCode: 201,
      message: 'Payment initiated',
      data: {
        paymentId: payment.payment_id,
        admissionId,
        amount: payment.amount,
        currency: 'INR',
        method,
        status: 'pending',
        gateway: isOnline
          ? {
              provider: 'configured_gateway',
              orderId,
              checkoutUrl: `https://payments.example.com/checkout/${orderId}`,
            }
          : null,
        createdAt: payment.createdAt.toISOString(),
      },
      timestamp: new Date().toISOString(),
    };

    if (idemRedisKey) {
      await redis.set(idemRedisKey, JSON.stringify({ status: 201, body }), 'EX', IDEM_TTL_SEC);
    }

    return res.status(201).json(body);
  } catch (err: any) {
    if (err?.code === 'P2002') {
      return fail(res, 'Duplicate idempotency key', 409, 'DUPLICATE_PAYMENT');
    }
    console.error('[ownerPayment] createAdmissionPayment', err);
    return fail(res, 'Failed to initiate payment', 500);
  }
};

// ---------------------------------------------------------------------------
// POST /owner/payments/{paymentId}/confirm — cash/manual confirmation
// ---------------------------------------------------------------------------
export const confirmPayment = async (req: Request, res: Response) => {
  try {
    const parsed = confirmPaymentSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0]?.message ?? 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    const { receivedAmount, transactionReference, receivedAt, notes, method } = parsed.data;
    const tenantId = req.tenantId as string;
    const paymentId = req.params.paymentId as string;
    const actorId = (req.user?.sub as string) ?? 'unknown';
    const role = String(req.user?.role ?? 'owner').toLowerCase();
    const prismaTenant = getTenantPrisma(tenantId);

    const payment = await prismaTenant.payment.findFirst({
      where: { payment_id: paymentId, tenant_id: tenantId },
    });
    if (!payment) return fail(res, 'Payment not found', 404, 'PAYMENT_NOT_FOUND');

    // Never collect twice
    if (payment.status === 'SUCCESS') {
      return fail(res, 'Payment already confirmed', 409, 'DUPLICATE_PAYMENT');
    }
    if (!['PENDING', 'INITIATED'].includes(payment.status)) {
      return fail(res, `Payment cannot be confirmed from status ${payment.status}`, 409, 'PAYMENT_STATE_INVALID');
    }

    if (Math.abs(round2(receivedAmount) - round2(payment.amount)) > 0.01) {
      return fail(res, 'receivedAmount does not match payment amount', 422, 'AMOUNT_MISMATCH');
    }

    const admissionId = payment.admission_id;
    if (admissionId) {
      // Outstanding may have changed since the intent was created
      const { balance } = await outstandingFor(prismaTenant, tenantId, admissionId);
      if (round2(receivedAmount) > balance + 0.01) {
        return fail(res, 'Amount exceeds outstanding balance', 422, 'AMOUNT_EXCEEDS_OUTSTANDING');
      }
    }

    // Atomic: mark paid, allocate to obligations, activate admission, audit
    const result = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.tenant_id', ${tenantId}, true)`;

      const updated = await tx.payment.update({
        where: { payment_id: paymentId },
        data: {
          status: 'SUCCESS',
          ...(transactionReference ? { provider_payment_id: transactionReference } : {}),
        },
      });

      let seatId: string | null = null;
      let admissionStatus = 'active';

      if (admissionId) {
        const admission = await tx.admission.findUnique({ where: { admission_id: admissionId } });

        // Allocate payment across outstanding obligations (earliest first)
        const obligations = await tx.feeObligation.findMany({
          where: { tenant_id: tenantId, admission_id: admissionId },
          orderBy: { due_date: 'asc' },
        });
        let remaining = round2(payment.amount);
        for (const o of obligations) {
          if (remaining <= 0.009) break;
          if (['PAID', 'WAIVED', 'CANCELLED'].includes(o.status)) continue;
          const bal = round2(o.amount_due - o.amount_paid);
          if (bal <= 0.009) continue;
          const pay = round2(Math.min(bal, remaining));
          const newPaid = round2(o.amount_paid + pay);
          await tx.feeObligation.update({
            where: { obligation_id: o.obligation_id },
            data: {
              amount_paid: newPaid,
              status: newPaid >= o.amount_due - 0.009 ? 'PAID' : 'PARTIALLY_PAID',
            },
          });
          await tx.paymentAllocation.create({
            data: {
              tenant_id: tenantId,
              payment_id: paymentId,
              obligation_id: o.obligation_id,
              amount: pay,
            },
          });
          remaining = round2(remaining - pay);
        }

        // Activate admission once fully settled
        const { balance } = await outstandingFor(tx, tenantId, admissionId);
        if (admission && admission.status === 'PENDING_PAYMENT' && balance <= 0.009) {
          await tx.admission.update({
            where: { admission_id: admissionId },
            data: { status: 'ACTIVE' },
          });
          admissionStatus = 'active';
        } else if (admission) {
          admissionStatus = ADMISSION_STATUS_DOC[admission.status] ?? admission.status.toLowerCase();
        }

        const assignment = await tx.seatAssignment.findFirst({
          where: { tenant_id: tenantId, admission_id: admissionId, status: 'ACTIVE' },
        });
        seatId = assignment?.seat_id ?? null;
      }

      await tx.activityLog.create({
        data: {
          tenant_id: tenantId,
          actor_id: actorId,
          role,
          action: 'payment_confirmed',
          metadata: {
            paymentId,
            admissionId: admissionId ?? null,
            receivedAmount,
            receivedAt: receivedAt ?? null,
            notes: notes ?? null,
            method: method ?? payment.method,
          },
        },
      });

      return { updated, seatId, admissionStatus };
    }, { timeout: 30_000, maxWait: 10_000 });

    // Release seat hold (payment completed)
    if (admissionId) {
      await redis.del(`admission_reservation:${admissionId}`);
      if (result.seatId) await redis.del(`seat_reservation:${result.seatId}`);
    }

    return ok(
      res,
      {
        paymentId,
        admissionId: admissionId ?? null,
        status: 'paid',
        amount: result.updated.amount,
        currency: 'INR',
        receiptNumber: receiptNumberFor(result.updated),
        admissionStatus: result.admissionStatus,
      },
      'Payment confirmed successfully'
    );
  } catch (err) {
    console.error('[ownerPayment] confirmPayment', err);
    return fail(res, 'Failed to confirm payment', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/payments/{paymentId} — status
// ---------------------------------------------------------------------------
export const getPaymentStatus = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const paymentId = req.params.paymentId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const payment = await prismaTenant.payment.findFirst({
      where: { payment_id: paymentId, tenant_id: tenantId },
      include: { admission: { select: { status: true } } },
    });
    if (!payment) return fail(res, 'Payment not found', 404, 'PAYMENT_NOT_FOUND');

    return ok(
      res,
      {
        paymentId: payment.payment_id,
        status: PAYMENT_STATUS_DOC[payment.status] ?? String(payment.status).toLowerCase(),
        amount: payment.amount,
        currency: payment.currency,
        method: methodFromDb(payment.method),
        transactionReference: payment.provider_payment_id,
        paidAt: payment.status === 'SUCCESS' ? payment.updatedAt.toISOString() : null,
        receiptNumber: payment.status === 'SUCCESS' ? receiptNumberFor(payment) : null,
        receiptUrl: payment.receipt_url,
        admissionStatus: payment.admission
          ? (ADMISSION_STATUS_DOC[payment.admission.status] ??
             payment.admission.status.toLowerCase())
          : null,
      },
      'Payment status retrieved'
    );
  } catch (err) {
    console.error('[ownerPayment] getPaymentStatus', err);
    return fail(res, 'Failed to fetch payment status', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/payments/{paymentId}/receipt
// ---------------------------------------------------------------------------
export const getPaymentReceipt = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId as string;
    const paymentId = req.params.paymentId as string;
    const prismaTenant = getTenantPrisma(tenantId);

    const payment = await prismaTenant.payment.findFirst({
      where: { payment_id: paymentId, tenant_id: tenantId },
      include: { student: { select: { name: true, mobile: true } } },
    });
    if (!payment) return fail(res, 'Payment not found', 404, 'PAYMENT_NOT_FOUND');
    if (payment.status !== 'SUCCESS') {
      return fail(res, 'Receipt is only available after payment', 409, 'PAYMENT_NOT_PAID');
    }

    const validUntil = new Date(Date.now() + 24 * 3600 * 1000);

    return ok(
      res,
      {
        receiptNumber: receiptNumberFor(payment),
        paymentId: payment.payment_id,
        admissionId: payment.admission_id,
        student: payment.student,
        amount: payment.amount,
        currency: payment.currency,
        method: methodFromDb(payment.method),
        transactionReference: payment.provider_payment_id,
        paidAt: payment.updatedAt.toISOString(),
        issuedAt: new Date().toISOString(),
        validUntil: validUntil.toISOString(),
        downloadUrl: null,
        receiptUrl: payment.receipt_url,
      },
      'Receipt retrieved'
    );
  } catch (err) {
    console.error('[ownerPayment] getPaymentReceipt', err);
    return fail(res, 'Failed to fetch receipt', 500);
  }
};
