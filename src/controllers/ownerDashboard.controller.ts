import { Request, Response } from 'express';
import { getTenantPrisma } from '../config/prisma';
import { redis } from '../config/redis';
import {
  switchHubSchema,
  hubParamsSchema,
  floorZoneParamsSchema,
  dashboardQuerySchema,
  dashboardSeatsQuerySchema,
} from '../validations/ownerDashboard.validation';
import { computeBusinessStats, computeRevenue } from '../services/dashboardStats.service';
import { toApiOffer } from './offer.controller';
import { ok, fail } from '../utils/response';

// ---------------------------------------------------------------------------
// Hub helpers — a "hub" maps to a Library (branch) in this schema.
// ---------------------------------------------------------------------------
const ACTIVE_HUB_KEY = (tenantId: string) => `active_hub:${tenantId}`;

function zoneDisplayName(name: string | null | undefined): string {
  const base = (name ?? 'General').trim() || 'General';
  return /zone/i.test(base) ? base : `${base} Zone`;
}

function zoneIdOf(name: string | null | undefined): string {
  return zoneDisplayName(name)
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '');
}

async function loadHub(prisma: any, tenantId: string, hubId: string) {
  return prisma.library.findFirst({
    where: { library_id: hubId, tenant_id: tenantId, status: 'active' },
  });
}

async function resolveHubId(
  prisma: any,
  tenantId: string,
  requested?: string
): Promise<string | null> {
  if (requested) {
    const lib = await loadHub(prisma, tenantId, requested);
    return lib ? lib.library_id : null;
  }
  const cached = await redis.get(ACTIVE_HUB_KEY(tenantId));
  if (cached) {
    const lib = await loadHub(prisma, tenantId, cached);
    if (lib) return lib.library_id;
  }
  const first = await prisma.library.findFirst({
    where: { tenant_id: tenantId, status: 'active' },
    orderBy: { createdAt: 'asc' },
  });
  return first?.library_id ?? null;
}

async function hubFloors(prisma: any, libraryId: string) {
  const floors = await prisma.floor.findMany({
    where: { library_id: libraryId, status: 'active' },
    orderBy: { createdAt: 'asc' },
    select: { floor_id: true, name: true },
  });
  return floors.map((f: any) => ({ id: f.floor_id, name: f.name }));
}

async function roomsOfHub(prisma: any, libraryId: string, floorId?: string) {
  return prisma.readingRoom.findMany({
    where: {
      library_id: libraryId,
      status: 'active',
      ...(floorId ? { floor_id: floorId } : {}),
    },
    select: { room_id: true, type: true, roomType: { select: { name: true } } },
  });
}

async function hubZones(prisma: any, libraryId: string, floorId?: string) {
  const rooms = await roomsOfHub(prisma, libraryId, floorId);
  const seen = new Map<string, string>();
  for (const room of rooms) {
    const name = zoneDisplayName(room.roomType?.name ?? room.type);
    const id = zoneIdOf(name);
    if (!seen.has(id)) seen.set(id, name);
  }
  return Array.from(seen.entries()).map(([id, name]) => ({ id, name }));
}

function roomMatchesZone(room: any, zoneId: string): boolean {
  return zoneIdOf(room.roomType?.name ?? room.type) === zoneId;
}

type SeatMetrics = {
  totalSeats: number;
  filledSeats: number;
  vacantSeats: number;
  pendingSeats: number;
};

function percentagesOf(m: SeatMetrics) {
  const pct = (n: number) =>
    m.totalSeats === 0 ? 0 : Math.round((n / m.totalSeats) * 10000) / 100;
  return {
    filledPercentage: pct(m.filledSeats),
    vacantPercentage: pct(m.vacantSeats),
    pendingPercentage: pct(m.pendingSeats),
  };
}

async function seatMetrics(
  prisma: any,
  libraryId: string,
  floorId?: string,
  zoneId?: string
): Promise<SeatMetrics> {
  let rooms = await roomsOfHub(prisma, libraryId, floorId);
  if (zoneId) rooms = rooms.filter((r: any) => roomMatchesZone(r, zoneId));
  const roomIds = rooms.map((r: any) => r.room_id);

  const seats =
    roomIds.length === 0
      ? []
      : await prisma.seat.findMany({
          where: { status: 'ACTIVE', room_id: { in: roomIds } },
          select: {
            seat_id: true,
            assignments: {
              where: { status: 'ACTIVE' },
              select: { seat_id: true },
            },
          },
        });

  // Seats held by an in-flight admission/booking (redis hold, no active assignment)
  const held = new Set<string>();
  try {
    const keys = await redis.keys('seat_reservation:*');
    for (const key of keys) held.add(key.slice('seat_reservation:'.length));
  } catch {
    // redis unavailable: pending counts as 0
  }

  let filledSeats = 0;
  let pendingSeats = 0;
  for (const seat of seats) {
    if (seat.assignments.length > 0) filledSeats += 1;
    else if (held.has(seat.seat_id)) pendingSeats += 1;
  }
  const totalSeats = seats.length;
  const vacantSeats = totalSeats - filledSeats - pendingSeats;
  return { totalSeats, filledSeats, vacantSeats, pendingSeats };
}

async function unreadCount(prisma: any): Promise<number> {
  return prisma.notification.count({ where: { isRead: false } });
}

function quickActionsOf(stats: { overdueCount: number }, coordinatorCount: number) {
  return [
    {
      id: 'add_student',
      label: 'Add Students',
      iconKey: 'school',
      targetRoute: '/owner-add-student',
      badgeCount: null,
    },
    {
      id: 'fee_collection',
      label: 'Fee Collection',
      iconKey: 'currency_rupee',
      targetRoute: '/owner-fee-collection',
      badgeCount: null,
    },
    {
      id: 'overdue_list',
      label: 'Overdue List',
      iconKey: 'error',
      targetRoute: '/owner/fee-reminders',
      badgeCount: stats.overdueCount,
    },
    {
      id: 'expenses',
      label: 'Expenses',
      iconKey: 'wallet',
      targetRoute: '/owner/expenses',
      badgeCount: null,
    },
    {
      id: 'coordinators',
      label: 'Coordinators',
      iconKey: 'person',
      targetRoute: '/manage-coordinators',
      badgeCount: coordinatorCount,
    },
  ];
}

function businessStatsArray(s: {
  overdueCount: number;
  totalStudents: number;
  overdueAmount: number;
  todayCollection: number;
  monthlyRevenue: number;
  visitToday: number;
}) {
  return [
    {
      id: 'delay_overdue',
      title: 'Delay / Overdue',
      value: String(s.overdueCount),
      numericValue: s.overdueCount,
      targetRoute: '/owner/fee-reminders',
    },
    {
      id: 'total_students',
      title: 'Total Students',
      value: String(s.totalStudents),
      numericValue: s.totalStudents,
      targetRoute: '/owner/students',
    },
    {
      id: 'overdue_amount',
      title: 'Overdue Amount',
      value: String(Math.round(s.overdueAmount)),
      numericValue: Math.round(s.overdueAmount * 100) / 100,
      targetRoute: '/owner/advance-dues',
    },
    {
      id: 'today_collection',
      title: "Today's Collection",
      value: String(Math.round(s.todayCollection)),
      numericValue: Math.round(s.todayCollection * 100) / 100,
      targetRoute: '/owner/transactions',
    },
    {
      id: 'monthly_revenue',
      title: 'Monthly Revenue',
      value: String(Math.round(s.monthlyRevenue)),
      numericValue: Math.round(s.monthlyRevenue * 100) / 100,
      targetRoute: '/owner/analytics',
    },
    {
      id: 'visit_today',
      title: 'Visit Today',
      value: String(s.visitToday),
      numericValue: s.visitToday,
      targetRoute: '/add-visitor',
    },
  ];
}

// ---------------------------------------------------------------------------
// GET /owner/hubs
// ---------------------------------------------------------------------------
export const listHubs = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const libraries = await prisma.library.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      orderBy: { createdAt: 'asc' },
    });

    const activeHubId = await resolveHubId(prisma, tenantId);

    const hubs = [];
    for (let i = 0; i < libraries.length; i++) {
      const lib = libraries[i];
      const totalSeats = await prisma.seat.count({
        where: { status: 'ACTIVE', room: { library_id: lib.library_id } },
      });
      const occupiedSeats = await prisma.seatAssignment.count({
        where: { status: 'ACTIVE', seat: { room: { library_id: lib.library_id } } },
      });
      const activeStudents = await prisma.seatAssignment.findMany({
        where: { status: 'ACTIVE', seat: { room: { library_id: lib.library_id } } },
        select: { student_id: true },
        distinct: ['student_id'],
      });
      const initials = (lib.name ?? 'HUB')
        .split(/\s+/)
        .filter(Boolean)
        .slice(0, 3)
        .map((w: string) => w[0]!.toUpperCase())
        .join('');
      hubs.push({
        id: lib.library_id,
        name: lib.name,
        code: lib.branch_name ?? `${initials}-${String(i + 1).padStart(3, '0')}`,
        isActive: true,
        isPrimary: i === 0,
        location: lib.city ?? null,
        totalSeats,
        occupiedSeats,
        activeStudents: activeStudents.length,
      });
    }

    return ok(
      res,
      { activeHubId, totalHubs: hubs.length, hubs },
      'Hubs fetched successfully'
    );
  } catch (error) {
    console.error('[ownerDashboard] listHubs', error);
    return fail(res, 'Failed to fetch hubs', 500);
  }
};

// ---------------------------------------------------------------------------
// PUT /owner/hubs/switch
// ---------------------------------------------------------------------------
export const switchHub = async (req: Request, res: Response) => {
  try {
    const parsed = switchHubSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const hub = await loadHub(prisma, tenantId, parsed.data.hubId);
    if (!hub) return fail(res, 'Hub not found', 404, 'HUB_NOT_FOUND');

    await redis.set(ACTIVE_HUB_KEY(tenantId), hub.library_id);

    const totalFloors = await prisma.floor.count({
      where: { library_id: hub.library_id, status: 'active' },
    });

    return ok(
      res,
      { activeHubId: hub.library_id, activeHubName: hub.name, totalFloors },
      'Hub switched successfully'
    );
  } catch (error) {
    console.error('[ownerDashboard] switchHub', error);
    return fail(res, 'Failed to switch hub', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/hubs/:hubId/floors
// ---------------------------------------------------------------------------
export const getHubFloors = async (req: Request, res: Response) => {
  try {
    const parsed = hubParamsSchema.safeParse(req.params);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const hub = await loadHub(prisma, tenantId, parsed.data.hubId);
    if (!hub) return fail(res, 'Hub not found', 404, 'HUB_NOT_FOUND');

    const floors = await hubFloors(prisma, hub.library_id);
    return ok(res, { floors }, 'Floors fetched successfully');
  } catch (error) {
    console.error('[ownerDashboard] getHubFloors', error);
    return fail(res, 'Failed to fetch floors', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/hubs/:hubId/floors/:floorId/zones
// ---------------------------------------------------------------------------
export const getHubFloorZones = async (req: Request, res: Response) => {
  try {
    const parsed = floorZoneParamsSchema.safeParse(req.params);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const hub = await loadHub(prisma, tenantId, parsed.data.hubId);
    if (!hub) return fail(res, 'Hub not found', 404, 'HUB_NOT_FOUND');

    const floor = await prisma.floor.findFirst({
      where: {
        floor_id: parsed.data.floorId,
        library_id: hub.library_id,
        status: 'active',
      },
    });
    if (!floor) return fail(res, 'Floor not found', 404, 'FLOOR_NOT_FOUND');

    const zones = await hubZones(prisma, hub.library_id, floor.floor_id);
    return ok(res, { zones }, 'Zones fetched successfully');
  } catch (error) {
    console.error('[ownerDashboard] getHubFloorZones', error);
    return fail(res, 'Failed to fetch zones', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/dashboard/seats
// ---------------------------------------------------------------------------
export const getDashboardSeats = async (req: Request, res: Response) => {
  try {
    const parsed = dashboardSeatsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const { hubId, floorId, zoneId } = parsed.data;

    const hub = await loadHub(prisma, tenantId, hubId);
    if (!hub) return fail(res, 'Hub not found', 404, 'HUB_NOT_FOUND');

    const scopedFloor = floorId && floorId !== 'all' ? floorId : undefined;
    const scopedZone = zoneId && zoneId !== 'all' ? zoneId : undefined;

    const metrics = await seatMetrics(prisma, hub.library_id, scopedFloor, scopedZone);

    return ok(
      res,
      {
        hubId: hub.library_id,
        floorId: floorId ?? 'all',
        zoneId: zoneId ?? 'all',
        summary: metrics,
        percentages: percentagesOf(metrics),
      },
      'Seat metrics fetched successfully'
    );
  } catch (error) {
    console.error('[ownerDashboard] getDashboardSeats', error);
    return fail(res, 'Failed to fetch seat metrics', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/dashboard/quick-actions
// ---------------------------------------------------------------------------
export const getQuickActions = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const stats = await computeBusinessStats(prisma, null);
    const coordinatorCount = await prisma.coordinator.count({
      where: { status: 'active' },
    });

    return ok(
      res,
      { actions: quickActionsOf(stats, coordinatorCount) },
      'Quick actions fetched successfully'
    );
  } catch (error) {
    console.error('[ownerDashboard] getQuickActions', error);
    return fail(res, 'Failed to fetch quick actions', 500);
  }
};

// ---------------------------------------------------------------------------
// GET /owner/dashboard — composed payload
// ---------------------------------------------------------------------------
export const getDashboard = async (req: Request, res: Response) => {
  try {
    const parsed = dashboardQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return fail(res, parsed.error.issues[0].message, 400, 'VALIDATION_FAILED');
    }
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);
    const query = parsed.data;

    const headerHubId = (req.get('X-Hub-Id') || '').trim() || undefined;
    const hubId = await resolveHubId(prisma, tenantId, query.hubId ?? headerHubId);
    if (!hubId) return fail(res, 'No hub available', 404, 'HUB_NOT_FOUND');

    const hub = await loadHub(prisma, tenantId, hubId);
    if (!hub) return fail(res, 'Hub not found', 404, 'HUB_NOT_FOUND');

    const owner = await prisma.owner.findUnique({
      where: { tenant_id: tenantId },
      select: { name: true },
    });
    const libraries = await prisma.library.findMany({
      where: { tenant_id: tenantId, status: 'active' },
      select: { library_id: true },
    });

    const scopedFloor = query.floorId && query.floorId !== 'all' ? query.floorId : undefined;
    const scopedZone = query.zoneId && query.zoneId !== 'all' ? query.zoneId : undefined;

    const floors = await hubFloors(prisma, hub.library_id);
    const zones = await hubZones(prisma, hub.library_id, scopedFloor);
    const selectedFloor = scopedFloor
      ? floors.find((f: any) => f.id === scopedFloor) ?? null
      : null;
    const selectedZone = scopedZone
      ? zones.find((z: any) => z.id === scopedZone) ?? { id: scopedZone, name: scopedZone }
      : null;

    const metrics = await seatMetrics(prisma, hub.library_id, scopedFloor, scopedZone);
    const stats = await computeBusinessStats(prisma, hub.library_id);
    const revenue = await computeRevenue(prisma, hub.library_id, query.revenuePeriod);
    const coordinatorCount = await prisma.coordinator.count({
      where: { status: 'active' },
    });
    const unread = await unreadCount(prisma);

    // Active offer banner (same rules as GET /dashboard/offers/active)
    const now = new Date();
    const offers = await prisma.offer.findMany({
      where: {
        status: 'active',
        is_visible: true,
        AND: [
          { OR: [{ end_date: null }, { end_date: { gte: now } }] },
          { OR: [{ expires_at: null }, { expires_at: { gt: now } }] },
          { OR: [{ library_id: null }, { library_id: hub.library_id }] },
        ],
      },
      orderBy: { createdAt: 'desc' },
      take: 1,
    });

    const data = {
      header: {
        user: {
          id: tenantId,
          fullName: owner?.name ?? null,
          role: 'owner',
          avatarUrl: null,
          hasUnreadNotifications: unread > 0,
          unreadNotificationsCount: unread,
        },
        activeHub: {
          id: hub.library_id,
          name: hub.name,
          location: hub.city ?? null,
          hasMultipleHubs: libraries.length > 1,
          totalHubsCount: libraries.length,
        },
      },
      seatOverview: {
        filterOptions: { floors, zones },
        selectedFloor,
        selectedZone,
        metrics: {
          ...metrics,
          ...percentagesOf(metrics),
        },
      },
      bannerOffer: offers.length > 0 ? toApiOffer(offers[0]) : null,
      businessOverview: { stats: businessStatsArray(stats) },
      revenueOverview: {
        period: revenue.period,
        currency: revenue.currency,
        totalRevenue: revenue.totalRevenue,
        previousPeriodRevenue: revenue.previousPeriodRevenue,
        growthPercentage: revenue.growthPercentage,
        chart: { points: revenue.chart },
      },
      quickActions: quickActionsOf(stats, coordinatorCount),
      floatingAction: {
        id: 'add_student',
        label: 'Add Students',
        iconKey: 'school',
        targetRoute: '/owner-add-student',
      },
    };

    return ok(res, data, 'Dashboard loaded successfully');
  } catch (error) {
    console.error('[ownerDashboard] getDashboard', error);
    return fail(res, 'Failed to load dashboard', 500);
  }
};
