import type { getTenantPrisma } from '../config/prisma';

type PrismaTenant = ReturnType<typeof getTenantPrisma>;

export const CURRENCY = 'INR';
export const OVERDUE_STATUSES = ['DUE', 'PARTIALLY_PAID', 'OVERDUE'] as const;

// Asia/Kolkata (UTC+5:30) - fixed business timezone for day/month boundaries
const IST_OFFSET_MIN = 330;

export function istDayStart(d: Date): Date {
  const utc = d.getTime() + d.getTimezoneOffset() * 60000;
  const ist = new Date(utc + IST_OFFSET_MIN * 60000);
  ist.setHours(0, 0, 0, 0);
  return new Date(ist.getTime() - IST_OFFSET_MIN * 60000);
}

export function addDays(d: Date, days: number): Date {
  const x = new Date(d);
  x.setDate(x.getDate() + days);
  return x;
}

export function addMonths(d: Date, months: number): Date {
  const x = new Date(d);
  x.setMonth(x.getMonth() + months);
  return x;
}

export function isoDateIST(d: Date): string {
  const shifted = new Date(
    d.getTime() + d.getTimezoneOffset() * 60000 + IST_OFFSET_MIN * 60000
  );
  const y = shifted.getFullYear();
  const m = String(shifted.getMonth() + 1).padStart(2, '0');
  const day = String(shifted.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

function paymentLibraryWhere(libraryId?: string | null) {
  return libraryId
    ? {
        OR: [
          { admission: { feePlan: { library_id: libraryId } } },
          {
            student: {
              seatAssignments: {
                some: { status: 'ACTIVE', seat: { room: { library_id: libraryId } } },
              },
            },
          },
        ],
      }
    : {};
}

export type BusinessStats = {
  overdueCount: number;
  totalStudents: number;
  overdueAmount: number;
  todayCollection: number;
  monthlyRevenue: number;
  visitToday: number;
};

export async function computeBusinessStats(
  prisma: PrismaTenant,
  libraryId?: string | null
): Promise<BusinessStats> {
  const now = new Date();
  const dayStart = istDayStart(now);
  const dayEnd = addDays(dayStart, 1);
  const monthStart = new Date(dayStart);
  monthStart.setDate(1);

  let libraryStudentIds: string[] | null = null;
  if (libraryId) {
    const assignments = await prisma.seatAssignment.findMany({
      where: { status: 'ACTIVE', seat: { room: { library_id: libraryId } } },
      select: { student_id: true },
      distinct: ['student_id'],
    });
    libraryStudentIds = assignments.map((a) => a.student_id);
  }

  const studentScope =
    libraryStudentIds !== null ? { student_id: { in: libraryStudentIds } } : {};

  const overdueRows = await prisma.feeObligation.findMany({
    where: {
      due_date: { lt: now },
      status: { in: [...OVERDUE_STATUSES] },
      ...studentScope,
    },
    select: { student_id: true, amount_due: true, amount_paid: true },
  });
  const overdueStudentIds = new Set<string>();
  let overdueAmount = 0;
  for (const row of overdueRows) {
    const remaining = row.amount_due - row.amount_paid;
    if (remaining > 0) {
      overdueStudentIds.add(row.student_id);
      overdueAmount += remaining;
    }
  }

  let totalStudents: number;
  if (libraryStudentIds !== null) {
    totalStudents = await prisma.student.count({
      where: { status: 'active', student_id: { in: libraryStudentIds } },
    });
  } else {
    totalStudents = await prisma.student.count({ where: { status: 'active' } });
  }

  const paymentWhereBase = { status: 'SUCCESS' as const };
  const paymentLibraryWhereArg = paymentLibraryWhere(libraryId);

  const todayAgg = await prisma.payment.aggregate({
    where: {
      ...paymentWhereBase,
      ...paymentLibraryWhereArg,
      createdAt: { gte: dayStart, lt: dayEnd },
    },
    _sum: { amount: true },
  });

  const monthAgg = await prisma.payment.aggregate({
    where: {
      ...paymentWhereBase,
      ...paymentLibraryWhereArg,
      createdAt: { gte: monthStart, lt: dayEnd },
    },
    _sum: { amount: true },
  });

  const visitToday = await prisma.visitor.count({
    where: {
      ...(libraryId ? { library_id: libraryId } : {}),
      OR: [
        { scheduled_at: { gte: dayStart, lt: dayEnd } },
        { scheduled_at: null, checked_in_at: { gte: dayStart, lt: dayEnd } },
      ],
    },
  });

  return {
    overdueCount: overdueStudentIds.size,
    totalStudents,
    overdueAmount: Math.round(overdueAmount * 100) / 100,
    todayCollection: todayAgg._sum.amount ?? 0,
    monthlyRevenue: monthAgg._sum.amount ?? 0,
    visitToday,
  };
}

export type RevenuePeriod =
  | 'today'
  | 'this_week'
  | 'this_month'
  | 'last_month'
  | 'this_year';

export type RevenueStats = {
  period: RevenuePeriod;
  currency: string;
  totalRevenue: number;
  previousPeriodRevenue: number;
  growthPercentage: number | null;
  chart: Array<{ date: string; amount: number }>;
};

/** Monday of the IST week containing d. */
function istWeekStart(d: Date): Date {
  const day = istDayStart(d);
  const shifted = new Date(day.getTime() + IST_OFFSET_MIN * 60000);
  const localDow = (shifted.getDay() + 6) % 7; // Mon=0 .. Sun=6
  return addDays(day, -localDow);
}

export async function computeRevenue(
  prisma: PrismaTenant,
  libraryId: string | null | undefined,
  period: RevenuePeriod
): Promise<RevenueStats> {
  const now = new Date();
  const dayStart = istDayStart(now);

  let curStart: Date;
  let curEnd: Date;
  let prevStart: Date;
  let prevEnd: Date;
  let bucket: 'day' | 'month';

  if (period === 'today') {
    bucket = 'day';
    curStart = new Date(dayStart);
    curEnd = addDays(dayStart, 1);
    prevEnd = curStart;
    prevStart = addDays(curStart, -1);
  } else if (period === 'this_week') {
    bucket = 'day';
    curStart = istWeekStart(now);
    curEnd = addDays(dayStart, 1);
    prevEnd = curStart;
    prevStart = addDays(curStart, -7);
  } else if (period === 'this_month') {
    bucket = 'day';
    curStart = new Date(dayStart);
    curStart.setDate(1);
    curEnd = addDays(dayStart, 1);
    prevEnd = curStart;
    prevStart = addMonths(curStart, -1);
  } else if (period === 'last_month') {
    bucket = 'day';
    curEnd = new Date(dayStart);
    curEnd.setDate(1);
    curStart = addMonths(curEnd, -1);
    prevEnd = curStart;
    prevStart = addMonths(curEnd, -2);
  } else {
    // this_year
    bucket = 'month';
    curStart = new Date(dayStart);
    curStart.setMonth(0, 1);
    curEnd = addDays(dayStart, 1);
    prevEnd = curStart;
    prevStart = new Date(curStart);
    prevStart.setFullYear(prevStart.getFullYear() - 1);
  }

  const libWhere = paymentLibraryWhere(libraryId);

  const curAgg = await prisma.payment.aggregate({
    where: { status: 'SUCCESS', ...libWhere, createdAt: { gte: curStart, lt: curEnd } },
    _sum: { amount: true },
  });
  const prevAgg = await prisma.payment.aggregate({
    where: { status: 'SUCCESS', ...libWhere, createdAt: { gte: prevStart, lt: prevEnd } },
    _sum: { amount: true },
  });

  const rows = await prisma.payment.findMany({
    where: { status: 'SUCCESS', ...libWhere, createdAt: { gte: curStart, lt: curEnd } },
    select: { amount: true, createdAt: true },
    orderBy: { createdAt: 'asc' },
  });

  const buckets = new Map<string, number>();
  if (bucket === 'day') {
    for (let d = new Date(curStart); d < curEnd; d = addDays(d, 1)) {
      buckets.set(isoDateIST(d), 0);
    }
  } else {
    for (let m = 0; m < 12; m++) {
      const d = new Date(curStart);
      d.setMonth(m, 1);
      buckets.set(`${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`, 0);
    }
  }

  for (const row of rows) {
    const key =
      bucket === 'day'
        ? isoDateIST(row.createdAt)
        : (() => {
            const d = new Date(
              row.createdAt.getTime() +
                row.createdAt.getTimezoneOffset() * 60000 +
                IST_OFFSET_MIN * 60000
            );
            return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
          })();
    if (buckets.has(key)) {
      buckets.set(key, (buckets.get(key) ?? 0) + row.amount);
    }
  }

  const chart = Array.from(buckets.entries()).map(([date, amount]) => ({
    date,
    amount: Math.round(amount * 100) / 100,
  }));

  const totalRevenue = curAgg._sum.amount ?? 0;
  const previousPeriodRevenue = prevAgg._sum.amount ?? 0;
  const growthPercentage =
    previousPeriodRevenue > 0
      ? Math.round(((totalRevenue - previousPeriodRevenue) / previousPeriodRevenue) * 1000) / 10
      : null;

  return {
    period,
    currency: CURRENCY,
    totalRevenue,
    previousPeriodRevenue,
    growthPercentage,
    chart,
  };
}
