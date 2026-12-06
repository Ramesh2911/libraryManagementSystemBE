import { z } from 'zod';
import { uuidField } from './common';

export const REVENUE_PERIODS = [
  'today',
  'this_week',
  'this_month',
  'last_month',
  'this_year',
] as const;

export const switchHubSchema = z.object({
  hubId: uuidField('Invalid hubId'),
});

export const hubParamsSchema = z.object({
  hubId: uuidField('Invalid hubId'),
});

export const floorZoneParamsSchema = z.object({
  hubId: uuidField('Invalid hubId'),
  floorId: uuidField('Invalid floorId'),
});

const allOrUuid = z
  .string()
  .refine((v) => v === 'all' || /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(v), {
    message: 'floorId must be all or a valid id',
  });

export const dashboardQuerySchema = z.object({
  hubId: uuidField('Invalid hubId').optional(),
  floorId: allOrUuid.optional(),
  zoneId: z.string().min(1).max(64).optional(),
  revenuePeriod: z.enum(REVENUE_PERIODS).default('this_month'),
});

export const dashboardSeatsQuerySchema = z.object({
  hubId: uuidField('Invalid hubId'),
  floorId: allOrUuid.optional(),
  zoneId: z.string().min(1).max(64).optional(),
});
