// Owner analytics + all-reading-rooms aggregations.
// Single source of truth for overview endpoints AND exports so numbers reconcile.
import {
  ResolvedPeriod,
  money,
  percent,
  changePercent,
  isoDateIST,
  dayNameIST,
  CURRENCY,
} from '../utils/period';

const OVERDUE_STATUSES = ['DUE', 'PARTIALLY_PAID', 'OVERDUE'] as const;
const ACTIVE_ASSIGNMENT = 'ACTIVE';

export interface OwnerActor {
  sub: string;
  role: string;
}

type Tx = any; // Prisma tenant client

function pctOrZero(n: number | null | undefined): number {
  return n ?? 0;
}

/** Resolve branch (library) ids in scope; optional branchIds filter. */
export async function resolveBranches(
  prisma: Tx,
  branchIds?: string[]
): Promise<Array<{ library_id: string; name: string; branch_name: string | null; status: string }>> {
  const libs = await prisma.library.findMany({
    where: {
      status: { not: 'deleted' },
      ...(branchIds && branchIds.length ? { library_id: { in: branchIds } } : {}),
    },
    select: {
      library_id: true,
      name: true,
      branch_name: true,
      status: true,
      address: true,
      city: true,
    },
    orderBy: { name: 'asc' },
  });
  return libs;
}

function branchLabel(l: { name: string; branch_name: string | null }): string {
  return l.branch_name || l.name;
}

/** Seat occupancy for given libraries (as-of now: ACTIVE seats + ACTIVE assignments). */
async function seatStats(prisma: Tx, libraryIds: string[]) {
  if (!libraryIds.length) {
    return { totalSeats: 0, occupiedSeats: 0, vacantSeats: 0, pendingSeats: 0, byLibrary: new Map() };
  }
  const seats = await prisma.seat.findMany({
    where: {
      status: 'ACTIVE',
      room: { library_id: { in: libraryIds }, status: 'active' },
    },
    select: {
      seat_id: true,
      room: { select: { library_id: true, floor_id: true } },
      assignments: {
        where: { status: ACTIVE_ASSIGNMENT },
        select: { student_id: true },
        take: 1,
      },
    },
  });

  const byLibrary = new Map<
    string,
    { totalSeats: number; occupiedSeats: number; vacantSeats: number; pendingSeats: number }
  >();
  let totalSeats = 0;
  let occupiedSeats = 0;
  let pendingSeats = 0;

  for (const s of seats) {
    const libId = s.room.library_id;
    if (!byLibrary.has(libId)) {
      byLibrary.set(libId, { totalSeats: 0, occupiedSeats: 0, vacantSeats: 0, pendingSeats: 0 });
    }
    const b = byLibrary.get(libId)!;
    b.totalSeats += 1;
    totalSeats += 1;
    const occupied = s.assignments.length > 0;
    if (occupied) {
      b.occupiedSeats += 1;
      occupiedSeats += 1;
    } else {
      b.vacantSeats += 1;
    }
  }

  // pending = occupied seats whose student has overdue balance (matches dashboard pendingSeats)
  const occupiedStudentIds = new Set<string>();
  for (const s of seats) {
    if (s.assignments[0]) occupiedStudentIds.add(s.assignments[0].student_id);
  }
  if (occupiedStudentIds.size > 0) {
    const overdueStudents = await prisma.feeObligation.findMany({
      where: {
        student_id: { in: [...occupiedStudentIds] },
        due_date: { lt: new Date() },
        status: { in: [...OVERDUE_STATUSES] },
      },
      select: { student_id: true, amount_due: true, amount_paid: true },
    });
    const pendingSet = new Set<string>();
    for (const o of overdueStudents) {
      if (o.amount_due - o.amount_paid > 0) pendingSet.add(o.student_id);
    }
    for (const s of seats) {
      const sid = s.assignments[0]?.student_id;
      if (sid && pendingSet.has(sid)) {
        const b = byLibrary.get(s.room.library_id);
        if (b) {
          b.pendingSeats += 1;
          pendingSeats += 1;
        }
      }
    }
  }

  return { totalSeats, occupiedSeats, pendingSeats, vacantSeats: totalSeats - occupiedSeats, byLibrary };
}

/** Floor-level seat occupancy across libraries. */
async function floorSeatStats(prisma: Tx, libraryIds: string[]) {
  if (!libraryIds.length) return [];
  const floors = await prisma.floor.findMany({
    where: { library_id: { in: libraryIds }, status: { not: 'deleted' } },
    select: {
      floor_id: true,
      name: true,
      library_id: true,
      readingRooms: {
        where: { status: 'active' },
        select: {
          seats: {
            where: { status: 'ACTIVE' },
            select: {
              seat_id: true,
              assignments: { where: { status: ACTIVE_ASSIGNMENT }, select: { student_id: true }, take: 1 },
            },
          },
        },
      },
    },
    orderBy: { name: 'asc' },
  });

  return floors.map((f: any) => {
    const seats = (f.readingRooms || []).flatMap((r: any) => r.seats || []);
    const totalSeats = seats.length;
    const occupiedSeats = seats.filter((s: any) => s.assignments.length > 0).length;
    return {
      floorId: f.floor_id,
      floorName: f.name,
      totalSeats,
      occupiedSeats,
      occupancyPercent: pctOrZero(percent(occupiedSeats, totalSeats)),
    };
  });
}

/** Distinct active students linked to libraries via ACTIVE seat assignment. */
async function studentsInLibraries(prisma: Tx, libraryIds: string[]): Promise<Set<string>> {
  if (!libraryIds.length) return new Set();
  const rows = await prisma.seatAssignment.findMany({
    where: { status: ACTIVE_ASSIGNMENT, seat: { room: { library_id: { in: libraryIds } } } },
    select: { student_id: true },
    distinct: ['student_id'],
  });
  return new Set(rows.map((r: any) => r.student_id));
}

/** SUCCESS payments in range, scoped to libraries (via admission feePlan OR active seat). */
function paymentWhere(libraryIds: string[], start: Date, end: Date) {
  const libScope =
    libraryIds.length > 0
      ? {
          OR: [
            { admission: { feePlan: { library_id: { in: libraryIds } } } },
            {
              student: {
                seatAssignments: {
                  some: { status: ACTIVE_ASSIGNMENT, seat: { room: { library_id: { in: libraryIds } } } },
                },
              },
            },
          ],
        }
      : {};
  return { status: 'SUCCESS', createdAt: { gte: start, lt: end }, ...libScope };
}

function expenseWhere(libraryIds: string[], start: Date, end: Date) {
  return {
    status: 'POSTED',
    deleted_at: null, // soft-deleted expenses excluded from analytics totals
    transaction_date: { gte: start, lt: end },
    ...(libraryIds.length ? { library_id: { in: libraryIds } } : {}),
  };
}

/** Build a time series of values keyed by IST calendar day (or month for long ranges). */
function seedDayBuckets(start: Date, end: Date): Map<string, number> {
  const map = new Map<string, number>();
  for (let d = new Date(start); d < end; d = new Date(d.getTime() + 86400000)) {
    map.set(isoDateIST(d), 0);
  }
  return map;
}

function seedMonthBuckets(start: Date, end: Date): Map<string, number> {
  const map = new Map<string, number>();
  const s = new Date(start);
  const e = new Date(end);
  let y = Number(isoDateIST(s).slice(0, 4));
  let m = Number(isoDateIST(s).slice(5, 7));
  const ey = Number(isoDateIST(new Date(e.getTime() - 1)).slice(0, 4));
  const em = Number(isoDateIST(new Date(e.getTime() - 1)).slice(5, 7));
  while (y < ey || (y === ey && m <= em)) {
    map.set(`${y}-${String(m).padStart(2, '0')}`, 0);
    m += 1;
    if (m > 12) {
      m = 1;
      y += 1;
    }
  }
  return map;
}

// ---------------------------------------------------------------------------
// API 1 — Owner Analytics overview
// ---------------------------------------------------------------------------

export async function buildAnalyticsOverview(
  prisma: Tx,
  rp: ResolvedPeriod,
  libraryIds: string[]
) {
  const { start, end, prevStart, prevEnd } = rp;

  // --- financial: revenue = SUCCESS payments; expenses = POSTED expenses ---
  // Sequential (not Promise.all): getTenantPrisma opens one tx per query; pool limit is 5.
  const curPay = await prisma.payment.aggregate({
    where: paymentWhere(libraryIds, start, end),
    _sum: { amount: true },
  });
  const prevPay = await prisma.payment.aggregate({
    where: paymentWhere(libraryIds, prevStart, prevEnd),
    _sum: { amount: true },
  });
  const curExp = await prisma.expense.aggregate({
    where: expenseWhere(libraryIds, start, end),
    _sum: { amount: true },
  });
  const prevExp = await prisma.expense.aggregate({
    where: expenseWhere(libraryIds, prevStart, prevEnd),
    _sum: { amount: true },
  });

  const totalRevenue = money(curPay._sum.amount);
  const totalExpenses = money(curExp._sum.amount);
  const netProfit = money(totalRevenue - totalExpenses);
  const prevRevenue = money(prevPay._sum.amount);
  const prevExpenses = money(prevExp._sum.amount);
  const prevNet = money(prevRevenue - prevExpenses);

  // --- revenue series (SUCCESS payments by day) ---
  const payRows = await prisma.payment.findMany({
    where: paymentWhere(libraryIds, start, end),
    select: { amount: true, createdAt: true },
    orderBy: { createdAt: 'asc' },
  });
  const spanDays = Math.ceil((end.getTime() - start.getTime()) / 86400000);
  const revBuckets = spanDays <= 92 ? seedDayBuckets(start, end) : seedMonthBuckets(start, end);
  for (const row of payRows) {
    const key = spanDays <= 92 ? isoDateIST(row.createdAt) : isoDateIST(row.createdAt).slice(0, 7);
    if (revBuckets.has(key)) revBuckets.set(key, (revBuckets.get(key) ?? 0) + row.amount);
  }
  const revenueSeries = [...revBuckets.entries()].map(([label, value]) => ({
    label,
    value: money(value),
  }));

  // --- seats + floors ---
  const seatAgg = await seatStats(prisma, libraryIds);
  const floors = await floorSeatStats(prisma, libraryIds);

  // --- students ---
  const studentIds = await studentsInLibraries(prisma, libraryIds);
  const idArr = [...studentIds];
  const studentScope = idArr.length ? { student_id: { in: idArr } } : { student_id: { in: ['__none__'] } };

  const activeStudents = idArr.length
    ? await prisma.student.count({ where: { status: 'active', student_id: { in: idArr } } })
    : 0;
  const totalStudents = idArr.length
    ? await prisma.student.count({ where: { student_id: { in: idArr } } })
    : 0;
  const newAdmissions = await prisma.admission.count({
    where: { ...studentScope, start_date: { gte: start, lt: end } },
  });
  const prevNewAdmissions = await prisma.admission.count({
    where: { ...studentScope, start_date: { gte: prevStart, lt: prevEnd } },
  });
  // renewal ≈ admission start in range where student had an earlier admission
  const renewals = await prisma.admission.count({
    where: {
      ...studentScope,
      start_date: { gte: start, lt: end },
      student: { admissions: { some: { start_date: { lt: start } } } },
    },
  });
  const leaving = await prisma.admission.count({
    where: {
      ...studentScope,
      OR: [
        { end_date: { gte: start, lt: end }, status: { in: ['COMPLETED', 'EXPIRED', 'CANCELLED'] } },
        { status: 'CANCELLED', updatedAt: { gte: start, lt: end } },
      ],
    },
  });

  // previous period total active (approximate: distinct students with admission before prevEnd)
  const prevTotalStudents = idArr.length
    ? (
        await prisma.admission.findMany({
          where: { ...studentScope, start_date: { lt: prevEnd } },
          select: { student_id: true },
          distinct: ['student_id'],
        })
      ).length
    : 0;

  // --- daily visits (AttendanceLog) ---
  const visitRows = await prisma.attendanceLog.findMany({
    where: {
      date: { gte: start, lt: end },
      ...(libraryIds.length ? { library_id: { in: libraryIds } } : {}),
    },
    select: { date: true, student_id: true },
  });
  const visitBuckets = seedDayBuckets(start, end);
  const visitByDayStudents = new Map<string, Set<string>>();
  for (const row of visitRows) {
    const key = isoDateIST(row.date);
    if (visitBuckets.has(key)) visitBuckets.set(key, (visitBuckets.get(key) ?? 0) + 1);
    if (!visitByDayStudents.has(key)) visitByDayStudents.set(key, new Set());
    visitByDayStudents.get(key)!.add(row.student_id);
  }
  const totalVisits = visitRows.length;
  const dayCount = Math.max(1, Math.ceil((end.getTime() - start.getTime()) / 86400000));
  const dailySeries = [...visitBuckets.entries()].map(([date, visits]) => {
    const d = new Date(date + 'T00:00:00Z');
    return { date, day: dayNameIST(d), visits };
  });

  // --- collections (SUCCESS payments in period) breakdown by category heuristic ---
  const collectionBreakdownRows = await prisma.payment.findMany({
    where: paymentWhere(libraryIds, start, end),
    select: {
      amount: true,
      admission: { select: { plan_id: true, feePlan: { select: { admission_fee: true } } } },
      allocations: { select: { amount: true, deposit_id: true, obligation_id: true } },
    },
  });
  let seatFeeCollected = 0;
  let admissionFeeCollected = 0;
  let depositCollected = 0;
  let totalCollected = 0;
  for (const p of collectionBreakdownRows) {
    totalCollected += p.amount;
    if (p.allocations && p.allocations.length) {
      for (const a of p.allocations) {
        if (a.deposit_id) depositCollected += a.amount;
        else if (a.obligation_id) seatFeeCollected += a.amount;
      }
    } else {
      // no allocation detail → treat as seat fee
      seatFeeCollected += p.amount;
    }
  }
  // admission fee portion: payments linked to admission with admission_fee plan — best-effort
  const admissionPay = await prisma.payment.aggregate({
    where: {
      ...paymentWhere(libraryIds, start, end),
      admission_id: { not: null },
      allocations: { some: { obligation_id: null, deposit_id: null } },
    },
    _sum: { amount: true },
  });
  admissionFeeCollected = money(admissionPay._sum.amount);
  // if allocations cover everything, admissionFee may double-count; recompute cleanly:
  if (collectionBreakdownRows.some((p: any) => p.allocations?.length)) {
    admissionFeeCollected = 0; // unknown split without explicit allocation tags
  }

  const collectionRate = percent(totalCollected, totalRevenue);
  const otherCollected = money(
    Math.max(0, totalCollected - seatFeeCollected - admissionFeeCollected - depositCollected)
  );

  // --- overdue as-of toDate (end exclusive → use end as "now" boundary) ---
  const overdueRows = await prisma.feeObligation.findMany({
    where: {
      due_date: { lt: end },
      status: { in: [...OVERDUE_STATUSES] },
      ...(idArr.length ? { student_id: { in: idArr } } : libraryIds.length ? { student_id: { in: [] } } : {}),
    },
    select: { student_id: true, due_date: true, amount_due: true, amount_paid: true },
  });
  // If library filter empty scope (no libs) → all; if libs but no students → empty
  let overdueTotal = 0;
  const overdueStudentSet = new Set<string>();
  const buckets = {
    '0_7_days': { amount: 0, studentsCount: 0, set: new Set<string>() },
    '8_15_days': { amount: 0, studentsCount: 0, set: new Set<string>() },
    '16_plus_days': { amount: 0, studentsCount: 0, set: new Set<string>() },
  };
  const asOf = end.getTime();
  for (const row of overdueRows) {
    const remaining = row.amount_due - row.amount_paid;
    if (remaining <= 0) continue;
    overdueTotal += remaining;
    overdueStudentSet.add(row.student_id);
    const ageDays = Math.floor((asOf - row.due_date.getTime()) / 86400000);
    const key = ageDays <= 7 ? '0_7_days' : ageDays <= 15 ? '8_15_days' : '16_plus_days';
    buckets[key].amount += remaining;
    buckets[key].set.add(row.student_id);
  }

  // --- previous period collections for comparison ---
  const prevCollectedAgg = await prisma.payment.aggregate({
    where: paymentWhere(libraryIds, prevStart, prevEnd),
    _sum: { amount: true },
  });
  const prevCollected = money(prevCollectedAgg._sum.amount);

  // --- insights (real, computed; empty array if nothing meaningful) ---
  const insights: any[] = [];
  const revChange = changePercent(totalRevenue, prevRevenue);
  if (revChange !== null && prevRevenue > 0) {
    insights.push({
      id: 'revenue_growth',
      type: 'revenue',
      title: 'Revenue Growth',
      description:
        revChange >= 0
          ? `Revenue increased ${revChange}% compared with the previous period.`
          : `Revenue decreased ${Math.abs(revChange)}% compared with the previous period.`,
      value: revChange,
      unit: 'percent',
      direction: revChange > 0 ? 'up' : revChange < 0 ? 'down' : 'neutral',
    });
  }
  if (newAdmissions > 0) {
    insights.push({
      id: 'student_growth',
      type: 'students',
      title: 'Student Growth',
      description: `${newAdmissions} new students joined during this period.`,
      value: newAdmissions,
      unit: 'students',
      direction: 'up',
    });
  }
  const occPercent = percent(seatAgg.occupiedSeats, seatAgg.totalSeats);
  if (occPercent !== null) {
    const topFloor = floors.length
      ? floors.reduce((a: any, b: any) => (b.occupancyPercent > a.occupancyPercent ? b : a))
      : null;
    insights.push({
      id: 'seat_utilization',
      type: 'seats',
      title: 'Seat Utilization',
      description: topFloor
        ? `${topFloor.floorName} currently has the highest occupancy.`
        : `Overall seat occupancy is ${occPercent}%.`,
      value: occPercent,
      unit: 'percent',
      direction: 'neutral',
    });
  }

  return {
    meta: {
      period: rp.period,
      fromDate: rp.fromDate,
      toDate: rp.toDate,
      timezone: rp.timezone,
      currency: rp.currency,
      generatedAt: rp.generatedAt,
    },
    financialOverview: {
      totalRevenue,
      totalExpenses,
      netProfit,
      previousPeriod: {
        totalRevenue: prevRevenue,
        totalExpenses: prevExpenses,
        netProfit: prevNet,
      },
      changes: {
        revenuePercent: changePercent(totalRevenue, prevRevenue),
        expensesPercent: changePercent(totalExpenses, prevExpenses),
        netProfitPercent: changePercent(netProfit, prevNet),
      },
    },
    revenue: {
      total: totalRevenue,
      comparisonPercent: revChange,
      comparisonLabel: 'vs_previous_period',
      series: revenueSeries,
    },
    seats: {
      totalSeats: seatAgg.totalSeats,
      occupiedSeats: seatAgg.occupiedSeats,
      vacantSeats: seatAgg.vacantSeats,
      occupancyPercent: pctOrZero(occPercent),
      floors,
    },
    students: {
      totalStudents,
      activeStudents,
      newStudents: newAdmissions,
      renewals,
      leavingStudents: leaving,
      previousPeriodTotal: prevTotalStudents,
      changePercent: changePercent(totalStudents, prevTotalStudents),
    },
    dailyVisits: {
      averagePerDay: Math.round((totalVisits / dayCount) * 100) / 100,
      totalVisits,
      series: dailySeries,
    },
    collections: {
      totalCollected,
      collectionRatePercent: pctOrZero(collectionRate),
      breakdown: [
        { label: 'Seat Fees', amount: money(seatFeeCollected) },
        { label: 'Admission Fees', amount: money(admissionFeeCollected) },
        { label: 'Other', amount: money(otherCollected + depositCollected) },
      ],
    },
    overdue: {
      totalAmount: money(overdueTotal),
      studentsCount: overdueStudentSet.size,
      byAge: [
        {
          bucket: '0_7_days',
          label: '0–7 days',
          amount: money(buckets['0_7_days'].amount),
          studentsCount: buckets['0_7_days'].set.size,
        },
        {
          bucket: '8_15_days',
          label: '8–15 days',
          amount: money(buckets['8_15_days'].amount),
          studentsCount: buckets['8_15_days'].set.size,
        },
        {
          bucket: '16_plus_days',
          label: '16+ days',
          amount: money(buckets['16_plus_days'].amount),
          studentsCount: buckets['16_plus_days'].set.size,
        },
      ],
    },
    insights,
  };
}

// ---------------------------------------------------------------------------
// API 2 — All Reading Rooms overview
// ---------------------------------------------------------------------------

export async function buildReadingRoomsOverview(
  prisma: Tx,
  rp: ResolvedPeriod,
  libraryIds: string[],
  libraries: Array<{ library_id: string; name: string; branch_name: string | null; status: string; address?: string; city?: string }>
) {
  const { start, end, prevStart, prevEnd } = rp;

  const seatAgg = await seatStats(prisma, libraryIds);
  const studentIds = await studentsInLibraries(prisma, libraryIds);
  const totalStudents = studentIds.size;

  // financials combined
  const curPay = await prisma.payment.aggregate({
    where: paymentWhere(libraryIds, start, end),
    _sum: { amount: true },
  });
  const curExp = await prisma.expense.aggregate({
    where: expenseWhere(libraryIds, start, end),
    _sum: { amount: true },
  });
  const prevPay = await prisma.payment.aggregate({
    where: paymentWhere(libraryIds, prevStart, prevEnd),
    _sum: { amount: true },
  });
  const totalIncome = money(curPay._sum.amount);
  const totalExpenses = money(curExp._sum.amount);
  const netIncome = money(totalIncome - totalExpenses);

  // monthly revenue series
  const payRows = await prisma.payment.findMany({
    where: paymentWhere(libraryIds, start, end),
    select: { amount: true, createdAt: true },
    orderBy: { createdAt: 'asc' },
  });
  const spanDays = Math.ceil((end.getTime() - start.getTime()) / 86400000);
  const revBuckets = spanDays <= 92 ? seedDayBuckets(start, end) : seedMonthBuckets(start, end);
  for (const row of payRows) {
    const key = spanDays <= 92 ? isoDateIST(row.createdAt) : isoDateIST(row.createdAt).slice(0, 7);
    if (revBuckets.has(key)) revBuckets.set(key, (revBuckets.get(key) ?? 0) + row.amount);
  }
  const monthlySeries = [...revBuckets.entries()].map(([d, amount]) => ({
    date: d,
    label: spanDays <= 92 ? formatShortLabel(d) : d,
    amount: money(amount),
  }));

  // per-branch financials
  const branchIncome = new Map<string, number>();
  const branchExpenses = new Map<string, number>();
  if (libraryIds.length) {
    const incRows = await prisma.payment.findMany({
      where: paymentWhere(libraryIds, start, end),
      select: {
        amount: true,
        admission: { select: { feePlan: { select: { library_id: true } } } },
        student: {
          select: {
            seatAssignments: {
              where: { status: ACTIVE_ASSIGNMENT },
              select: { seat: { select: { room: { select: { library_id: true } } } } },
            },
          },
        },
      },
    });
    for (const p of incRows) {
      // assign income to first known library
      let libId = p.admission?.feePlan?.library_id || p.student?.seatAssignments?.[0]?.seat?.room?.library_id;
      if (!libId && libraryIds.length === 1) libId = libraryIds[0];
      if (libId) branchIncome.set(libId, (branchIncome.get(libId) ?? 0) + p.amount);
    }
    const expRows = await prisma.expense.findMany({
      where: expenseWhere(libraryIds, start, end),
      select: { library_id: true, amount: true },
    });
    for (const e of expRows) {
      branchExpenses.set(e.library_id, (branchExpenses.get(e.library_id) ?? 0) + e.amount);
    }
  }

  // per-branch students (distinct via active seat)
  const branchStudents = new Map<string, Set<string>>();
  if (libraryIds.length) {
    const rows = await prisma.seatAssignment.findMany({
      where: { status: ACTIVE_ASSIGNMENT, seat: { room: { library_id: { in: libraryIds } } } },
      select: { student_id: true, seat: { select: { room: { select: { library_id: true } } } } },
    });
    for (const r of rows) {
      const libId = r.seat.room.library_id;
      if (!branchStudents.has(libId)) branchStudents.set(libId, new Set());
      branchStudents.get(libId)!.add(r.student_id);
    }
  }

  // per-branch movement (sequential — pool limit is 5)
  const branchMovement = new Map<string, { newThisMonth: number; renewals: number; leavingStudents: number }>();
  for (const libId of libraryIds) {
    const sids = [...(branchStudents.get(libId) ?? [])];
    const scope = sids.length ? { student_id: { in: sids } } : { student_id: { in: ['__none__'] } };
    const n = await prisma.admission.count({ where: { ...scope, start_date: { gte: start, lt: end } } });
    const r = await prisma.admission.count({
      where: {
        ...scope,
        start_date: { gte: start, lt: end },
        student: { admissions: { some: { start_date: { lt: start } } } },
      },
    });
    const l = await prisma.admission.count({
      where: {
        ...scope,
        OR: [
          { end_date: { gte: start, lt: end }, status: { in: ['COMPLETED', 'EXPIRED', 'CANCELLED'] } },
          { status: 'CANCELLED', updatedAt: { gte: start, lt: end } },
        ],
      },
    });
    branchMovement.set(libId, { newThisMonth: n, renewals: r, leavingStudents: l });
  }

  // expense breakdown by category
  const expByCat = await prisma.expense.groupBy({
    by: ['category'],
    where: expenseWhere(libraryIds, start, end),
    _sum: { amount: true },
  });
  const expenseItems = expByCat
    .map((row: any) => ({
      categoryId: slug(row.category),
      categoryName: row.category,
      amount: money(row._sum.amount ?? 0),
      percent: 0,
    }))
    .sort((a: any, b: any) => b.amount - a.amount);
  for (const item of expenseItems) {
    item.percent = pctOrZero(percent(item.amount, totalExpenses));
  }

  // branches array
  const branches = libraries.map((lib) => {
    const libId = lib.library_id;
    const seats = seatAgg.byLibrary.get(libId) || {
      totalSeats: 0,
      occupiedSeats: 0,
      vacantSeats: 0,
      pendingSeats: 0,
    };
    const income = money(branchIncome.get(libId) ?? 0);
    const expenses = money(branchExpenses.get(libId) ?? 0);
    const activeStudents = branchStudents.get(libId)?.size ?? 0;
    const mv = branchMovement.get(libId) || { newThisMonth: 0, renewals: 0, leavingStudents: 0 };
    return {
      branchId: libId,
      branchName: branchLabel(lib),
      totalSeats: seats.totalSeats,
      occupiedSeats: seats.occupiedSeats,
      pendingSeats: seats.pendingSeats,
      vacantSeats: seats.vacantSeats,
      occupancyPercent: pctOrZero(percent(seats.occupiedSeats, seats.totalSeats)),
      income,
      expenses,
      netIncome: money(income - expenses),
      activeStudents,
      newThisMonth: mv.newThisMonth,
      renewals: mv.renewals,
      leavingStudents: mv.leavingStudents,
    };
  });

  // student analytics totals
  let newThisMonth = 0;
  let renewalsTotal = 0;
  let leavingTotal = 0;
  for (const mv of branchMovement.values()) {
    newThisMonth += mv.newThisMonth;
    renewalsTotal += mv.renewals;
    leavingTotal += mv.leavingStudents;
  }
  const activeStudentsTotal = await prisma.student.count({
    where: {
      status: 'active',
      ...(totalStudents ? { student_id: { in: [...studentIds] } } : { student_id: { in: ['__none__'] } }),
    },
  });

  const totalBranches = libraries.length;
  const prevIncome = money(prevPay._sum.amount);

  return {
    meta: {
      period: rp.period,
      fromDate: rp.fromDate,
      toDate: rp.toDate,
      timezone: rp.timezone,
      currency: rp.currency,
      generatedAt: rp.generatedAt,
    },
    summary: {
      totalBranches,
      totalStudents,
      totalSeats: seatAgg.totalSeats,
      occupiedSeats: seatAgg.occupiedSeats,
      pendingSeats: seatAgg.pendingSeats,
      vacantSeats: seatAgg.vacantSeats,
      occupancyPercent: pctOrZero(percent(seatAgg.occupiedSeats, seatAgg.totalSeats)),
    },
    financialSummary: {
      totalIncome,
      totalExpenses,
      netIncome,
    },
    monthlyRevenue: {
      total: totalIncome,
      comparisonPercent: changePercent(totalIncome, prevIncome),
      series: monthlySeries,
    },
    branches,
    seatAnalytics: {
      totalSeats: seatAgg.totalSeats,
      occupiedSeats: seatAgg.occupiedSeats,
      pendingSeats: seatAgg.pendingSeats,
      vacantSeats: seatAgg.vacantSeats,
      occupancyPercent: pctOrZero(percent(seatAgg.occupiedSeats, seatAgg.totalSeats)),
      branches: branches.map((b) => ({
        branchId: b.branchId,
        branchName: b.branchName,
        totalSeats: b.totalSeats,
        occupiedSeats: b.occupiedSeats,
        pendingSeats: b.pendingSeats,
        vacantSeats: b.vacantSeats,
        occupancyPercent: b.occupancyPercent,
      })),
    },
    studentAnalytics: {
      totalStudents,
      newThisMonth,
      renewals: renewalsTotal,
      leavingStudents: leavingTotal,
      activeStudents: activeStudentsTotal,
      branches: branches.map((b) => ({
        branchId: b.branchId,
        branchName: b.branchName,
        totalStudents: b.activeStudents,
        newThisMonth: b.newThisMonth,
        renewals: b.renewals,
        leavingStudents: b.leavingStudents,
      })),
    },
    expenseBreakdown: {
      totalExpenses,
      items: expenseItems,
    },
  };
}

function formatShortLabel(dateIso: string): string {
  // "2026-10-05" → "5 Oct"
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const [y, m, d] = dateIso.split('-').map(Number);
  return `${d} ${months[m - 1]}`;
}

function slug(s: string): string {
  return s
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_|_$/g, '');
}

// ---------------------------------------------------------------------------
// API 3 — Branch list
// ---------------------------------------------------------------------------

export async function buildBranchList(
  prisma: Tx,
  libraries: Array<{ library_id: string; name: string; branch_name: string | null; status: string; address?: string; city?: string }>,
  page = 1,
  limit = 20
) {
  const total = libraries.length;
  const totalPages = Math.ceil(total / limit) || 0;
  const slice = libraries.slice((page - 1) * limit, page * limit);

  // Batch counts (avoid per-library Promise.all — pool limit is 5)
  const sliceIds = slice.map((l) => l.library_id);
  const floorCounts = new Map<string, number>();
  const roomCounts = new Map<string, number>();
  const seatCounts = new Map<string, number>();
  if (sliceIds.length) {
    const floors = await prisma.floor.groupBy({
      by: ['library_id'],
      where: { library_id: { in: sliceIds }, status: { not: 'deleted' } },
      _count: { _all: true },
    });
    floors.forEach((r: any) => floorCounts.set(r.library_id, r._count._all));
    const rooms = await prisma.readingRoom.groupBy({
      by: ['library_id'],
      where: { library_id: { in: sliceIds }, status: 'active' },
      _count: { _all: true },
    });
    rooms.forEach((r: any) => roomCounts.set(r.library_id, r._count._all));
    const roomSeats = await prisma.seat.findMany({
      where: { status: 'ACTIVE', room: { library_id: { in: sliceIds }, status: 'active' } },
      select: { room: { select: { library_id: true } } },
    });
    for (const s of roomSeats) {
      const id = s.room.library_id;
      seatCounts.set(id, (seatCounts.get(id) ?? 0) + 1);
    }
  }

  const items = slice.map((lib) => ({
    branchId: lib.library_id,
    branchName: branchLabel(lib),
    status: lib.status,
    address: (lib as any).address || (lib as any).city || '',
    totalFloors: floorCounts.get(lib.library_id) ?? 0,
    totalRooms: roomCounts.get(lib.library_id) ?? 0,
    totalSeats: seatCounts.get(lib.library_id) ?? 0,
  }));

  return {
    items,
    pagination: { page, limit, total, totalPages },
  };
}

// ---------------------------------------------------------------------------
// Detail rows for balance-sheet export (share filters with overview)
// ---------------------------------------------------------------------------

export async function buildBalanceSheetData(prisma: Tx, rp: ResolvedPeriod, libraryIds: string[], libraries: any[]) {
  const overview = await buildReadingRoomsOverview(prisma, rp, libraryIds, libraries);
  const analytics = await buildAnalyticsOverview(prisma, rp, libraryIds);
  const { start, end } = rp;
  const libIds = libraryIds.length ? libraryIds : undefined;

  // Room & seat details
  const seats = await prisma.seat.findMany({
    where: {
      status: 'ACTIVE',
      ...(libIds ? { room: { library_id: { in: libIds }, status: 'active' } } : { room: { status: 'active' } }),
    },
    select: {
      seat_id: true,
      seat_number: true,
      status: true,
      room: {
        select: {
          room_id: true,
          name: true,
          library_id: true,
          floor: { select: { floor_id: true, name: true } },
          library: { select: { name: true, branch_name: true } },
        },
      },
      assignments: {
        where: { status: ACTIVE_ASSIGNMENT },
        select: {
          student_id: true,
          start_at: true,
          end_at: true,
          student: { select: { name: true, mobile: true } },
        },
        take: 1,
      },
    },
    take: 5000,
  });

  // Student summary (active students with seats)
  const studentIds = await studentsInLibraries(prisma, libraryIds);
  const students = studentIds.size
    ? await prisma.student.findMany({
        where: { student_id: { in: [...studentIds] } },
        select: {
          student_id: true,
          name: true,
          mobile: true,
          status: true,
          admissions: {
            where: { status: 'ACTIVE' },
            select: {
              admission_id: true,
              start_date: true,
              end_date: true,
              fee_snapshot: true,
              feePlan: { select: { name: true, library_id: true } },
              feeObligations: {
                select: { amount_due: true, amount_paid: true, status: true, due_date: true },
              },
            },
            take: 1,
          },
          seatAssignments: {
            where: { status: ACTIVE_ASSIGNMENT },
            select: { seat: { select: { room: { select: { library_id: true } } } } },
            take: 1,
          },
        },
        take: 5000,
      })
    : [];

  // Fee collections (payments in range)
  const payments = await prisma.payment.findMany({
    where: paymentWhere(libraryIds, start, end),
    select: {
      payment_id: true,
      amount: true,
      method: true,
      status: true,
      createdAt: true,
      student: { select: { name: true, mobile: true, student_id: true } },
      admission: { select: { admission_id: true, feePlan: { select: { library_id: true, name: true } } } },
    },
    orderBy: { createdAt: 'desc' },
    take: 5000,
  });

  // Outstanding dues
  const dues = await prisma.feeObligation.findMany({
    where: {
      due_date: { lt: end },
      status: { in: [...OVERDUE_STATUSES] },
      ...(studentIds.size ? { student_id: { in: [...studentIds] } } : libraryIds.length ? { student_id: { in: [] } } : {}),
    },
    select: {
      obligation_id: true,
      due_date: true,
      amount_due: true,
      amount_paid: true,
      status: true,
      billing_period: true,
      student: {
        select: {
          student_id: true,
          name: true,
          mobile: true,
          seatAssignments: {
            where: { status: ACTIVE_ASSIGNMENT },
            select: { seat: { select: { room: { select: { library_id: true } } } } },
            take: 1,
          },
        },
      },
    },
    take: 5000,
  });

  // Deposits
  const deposits = await prisma.deposit.findMany({
    where: {
      ...(libIds ? { library_id: { in: libIds } } : {}),
      collected_at: { gte: start, lt: end },
    },
    select: {
      deposit_id: true,
      amount: true,
      refunded_amount: true,
      status: true,
      deposit_type: true,
      collected_at: true,
      library_id: true,
      student: { select: { name: true, mobile: true, student_id: true } },
    },
    take: 5000,
  });

  // Expenses
  const expenses = await prisma.expense.findMany({
    where: expenseWhere(libraryIds, start, end),
    select: {
      expense_id: true,
      category: true,
      amount: true,
      transaction_date: true,
      payment_method: true,
      description: true,
      status: true,
      library_id: true,
    },
    orderBy: { transaction_date: 'desc' },
    take: 5000,
  });

  // Deposits held (all time balance for scope)
  const depositsHeld = await prisma.deposit.aggregate({
    where: {
      ...(libIds ? { library_id: { in: libIds } } : {}),
      status: { in: ['HELD', 'REFUND_PENDING'] },
    },
    _sum: { amount: true, refunded_amount: true },
  });

  // Outstanding dues total (analytics.overdue already has it)
  const outstandingTotal = analytics.overdue.totalAmount;

  return { overview, analytics, seats, students, payments, dues, deposits, expenses, depositsHeld, outstandingTotal };
}
