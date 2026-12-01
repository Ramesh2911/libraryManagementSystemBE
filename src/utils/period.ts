// Shared period/date helpers for owner analytics + exports.
// Default business timezone: Asia/Kolkata (UTC+5:30).

export const DEFAULT_TZ = 'Asia/Kolkata';
export const CURRENCY = 'INR';
export const IST_OFFSET_MIN = 330;

export const PERIODS = [
  'today',
  'this_week',
  'this_month',
  'last_month',
  'this_year',
  'custom',
] as const;
export type Period = (typeof PERIODS)[number];

export class PeriodError extends Error {
  code: string;
  status: number;
  constructor(message: string, code = 'VALIDATION_FAILED', status = 400) {
    super(message);
    this.code = code;
    this.status = status;
  }
}

export interface ResolvedPeriod {
  period: Period;
  fromDate: string; // YYYY-MM-DD
  toDate: string; // YYYY-MM-DD
  timezone: string;
  currency: string;
  generatedAt: string; // ISO with offset
  // inclusive start (UTC Date), exclusive end (UTC Date)
  start: Date;
  end: Date;
  prevStart: Date;
  prevEnd: Date;
}

function pad(n: number): string {
  return String(n).padStart(2, '0');
}

/** Format a Date as YYYY-MM-DD in Asia/Kolkata. */
export function isoDateIST(d: Date): string {
  const shifted = new Date(
    d.getTime() + d.getTimezoneOffset() * 60000 + IST_OFFSET_MIN * 60000
  );
  return `${shifted.getFullYear()}-${pad(shifted.getMonth() + 1)}-${pad(shifted.getDate())}`;
}

/** Parse YYYY-MM-DD as IST midnight → UTC Date. */
export function parseDateOnlyIST(s: string): Date {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) {
    throw new PeriodError(`Invalid date format: ${s}. Use YYYY-MM-DD`);
  }
  const [y, m, d] = s.split('-').map(Number);
  const utcMs = Date.UTC(y, m - 1, d) - IST_OFFSET_MIN * 60000;
  return new Date(utcMs);
}

/** IST day start for a Date, as UTC Date. */
export function istDayStart(d: Date): Date {
  const s = isoDateIST(d);
  return parseDateOnlyIST(s);
}

function addDays(d: Date, days: number): Date {
  const x = new Date(d);
  x.setUTCDate(x.getUTCDate() + days);
  return x;
}

function addMonths(d: Date, months: number): Date {
  const x = new Date(d);
  x.setUTCMonth(x.getUTCMonth() + months);
  return x;
}

function formatISTGeneratedAt(d: Date): string {
  // e.g. 2026-10-26T10:30:00+05:30
  const shifted = new Date(
    d.getTime() + d.getTimezoneOffset() * 60000 + IST_OFFSET_MIN * 60000
  );
  const date = `${shifted.getFullYear()}-${pad(shifted.getMonth() + 1)}-${pad(shifted.getDate())}`;
  const time = `${pad(shifted.getHours())}:${pad(shifted.getMinutes())}:${pad(shifted.getSeconds())}`;
  return `${date}T${time}+05:30`;
}

export interface PeriodQuery {
  period?: string;
  fromDate?: string;
  toDate?: string;
  timezone?: string;
  branchIds?: string;
}

/**
 * Resolve query filters into a concrete date range + previous period.
 * Throws PeriodError on invalid input.
 */
export function resolvePeriod(query: PeriodQuery = {}): ResolvedPeriod {
  const timezone = query.timezone || DEFAULT_TZ;
  // Only Asia/Kolkata supported for now; others fall back with same IST math
  // (business timezone is fixed per deployment).
  const now = new Date();
  const todayStart = istDayStart(now);
  const tomorrowStart = addDays(todayStart, 1);

  let period: Period;
  if (query.period && !(PERIODS as readonly string[]).includes(query.period)) {
    throw new PeriodError(
      `Invalid period: ${query.period}. Allowed: ${PERIODS.join(', ')}`
    );
  }

  let start: Date;
  let end: Date; // exclusive
  let prevStart: Date;
  let prevEnd: Date;

  if (query.period === 'custom' || (!query.period && (query.fromDate || query.toDate))) {
    period = 'custom';
    if (!query.fromDate || !query.toDate) {
      throw new PeriodError('fromDate and toDate are required for custom period');
    }
    start = parseDateOnlyIST(query.fromDate);
    end = addDays(parseDateOnlyIST(query.toDate), 1);
    if (start.getTime() > end.getTime() - 1) {
      // start > toDate (after adding day, start > end means fromDate > toDate)
    }
    if (start.getTime() >= end.getTime()) {
      throw new PeriodError('fromDate must be before or equal to toDate');
    }
    const span = end.getTime() - start.getTime();
    prevEnd = start;
    prevStart = new Date(start.getTime() - span);
  } else {
    period = (query.period as Period) || 'this_month';
    if (period === 'today') {
      start = todayStart;
      end = tomorrowStart;
      prevStart = addDays(todayStart, -1);
      prevEnd = todayStart;
    } else if (period === 'this_week') {
      // Week starts Monday (IST)
      const dow = (isoDayOfWeek(todayStart) + 6) % 7; // Mon=0
      start = addDays(todayStart, -dow);
      end = addDays(start, 7);
      prevStart = addDays(start, -7);
      prevEnd = start;
    } else if (period === 'this_month') {
      start = new Date(todayStart);
      start.setUTCDate(1);
      end = tomorrowStart;
      prevEnd = start;
      prevStart = addMonths(start, -1);
    } else if (period === 'last_month') {
      end = new Date(todayStart);
      end.setUTCDate(1);
      start = addMonths(end, -1);
      prevEnd = start;
      prevStart = addMonths(end, -2);
    } else {
      // this_year
      start = new Date(Date.UTC(todayStart.getUTCFullYear(), 0, 1));
      // shift to IST midnight representation
      start = new Date(start.getTime() + IST_OFFSET_MIN * 60000 - IST_OFFSET_MIN * 60000);
      start = parseDateOnlyIST(`${todayStart.getUTCFullYear()}-01-01`);
      end = tomorrowStart;
      prevEnd = start;
      prevStart = parseDateOnlyIST(`${todayStart.getUTCFullYear() - 1}-01-01`);
    }
  }

  return {
    period,
    fromDate: isoDateIST(start),
    toDate: isoDateIST(new Date(end.getTime() - 1)),
    timezone,
    currency: CURRENCY,
    generatedAt: formatISTGeneratedAt(now),
    start,
    end,
    prevStart,
    prevEnd,
  };
}

function isoDayOfWeek(d: Date): number {
  // 0=Sun .. 6=Sat for the IST calendar date
  const shifted = new Date(
    d.getTime() + d.getTimezoneOffset() * 60000 + IST_OFFSET_MIN * 60000
  );
  return shifted.getUTCDay();
}

/** Day labels Mon..Sun for daily series. */
export const DAY_NAMES = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

export function dayNameIST(d: Date): string {
  return DAY_NAMES[isoDayOfWeek(d)];
}

/** Round money to 2 decimals. */
export function money(n: number | null | undefined): number {
  return Math.round((n ?? 0) * 100) / 100;
}

/** Percent with 2 decimals; null when denominator is 0. */
export function percent(num: number, den: number): number | null {
  if (!den) return null;
  return Math.round((num / den) * 10000) / 100;
}

/** Percent change from prev → cur; null when prev is 0. */
export function changePercent(cur: number, prev: number): number | null {
  if (!prev) return null;
  return Math.round(((cur - prev) / prev) * 10000) / 100;
}

/** Parse comma-separated branchIds query param. */
export function parseBranchIds(branchIds?: string): string[] | undefined {
  if (!branchIds) return undefined;
  const ids = branchIds
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  return ids.length ? ids : undefined;
}
