import { Request, Response } from 'express';
import { getTenantPrisma } from '../config/prisma';
import {
  createVisitorSchema,
  updateVisitorStatusSchema,
  updateVisitorSchema,
  listVisitorsQuerySchema,
} from '../validations/visitor.validation';
import { ok, fail, FieldError } from '../utils/response';

// API status (lowercase) <-> DB status (UPPERCASE)
const TO_DB_STATUS: Record<string, string> = {
  checked_in: 'CHECKED_IN',
  checked_out: 'CHECKED_OUT',
};
const TO_API_STATUS: Record<string, string> = {
  CHECKED_IN: 'checked_in',
  CHECKED_OUT: 'checked_out',
  SCHEDULED: 'checked_in', // create default maps to checked_in
  CANCELLED: 'checked_out',
};

function toApiVisitor(v: any) {
  return {
    id: v.visitor_id,
    full_name: v.name,
    phone_number: v.phone,
    whatsapp_number: v.whatsapp_number ?? '',
    email: v.email ?? '',
    purpose: v.purpose ?? '',
    company: v.company ?? '',
    persons: v.number_of_people,
    visit_date_time: v.scheduled_at ? v.scheduled_at.toISOString() : null,
    notes: v.notes ?? null,
    status: TO_API_STATUS[v.status] ?? v.status.toLowerCase(),
  };
}

// Doc-exact detail shape (visitor_view_edit_delete_api.md): nulls for absent values + timestamps
function toApiVisitorDetail(v: any) {
  return {
    id: v.visitor_id,
    full_name: v.name,
    phone_number: v.phone,
    whatsapp_number: v.whatsapp_number ?? null,
    email: v.email ?? null,
    purpose: v.purpose ?? null,
    other_purpose: v.other_purpose ?? null,
    company: v.company ?? null,
    persons: v.number_of_people,
    visit_date_time: v.scheduled_at ? v.scheduled_at.toISOString() : null,
    notes: v.notes ?? null,
    status: TO_API_STATUS[v.status] ?? v.status.toLowerCase(),
    created_at: v.createdAt.toISOString(),
    updated_at: v.updatedAt.toISOString(),
  };
}

function zodFieldErrors(error: any): FieldError[] {
  return (error.issues ?? []).map((i: any) => ({
    field: i.path?.join('.') || 'body',
    message: i.message,
  }));
}

export const getVisitors = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const prisma = getTenantPrisma(tenantId);

    const q = listVisitorsQuerySchema.parse(req.query);

    // Sequential (not Promise.all) - each op opens its own tx; parallel txs exhaust Render free pool
    const notDeleted = { deleted_at: null };
    const total_count = await prisma.visitor.count({ where: notDeleted });
    const checked_in_count = await prisma.visitor.count({ where: { ...notDeleted, status: 'CHECKED_IN' } });
    const checked_out_count = await prisma.visitor.count({ where: { ...notDeleted, status: 'CHECKED_OUT' } });

    // Summary counts exclude soft-deleted visitors (visitor_view_edit_delete_api.md); filters apply to array only
    const where: any = { ...notDeleted };
    if (q.libraryId) where.library_id = q.libraryId;
    if (q.status) where.status = TO_DB_STATUS[q.status];
    if (q.search) {
      const s = q.search;
      where.OR = [
        { name: { contains: s, mode: 'insensitive' } },
        { phone: { contains: s, mode: 'insensitive' } },
        { company: { contains: s, mode: 'insensitive' } },
      ];
    }
    if (q.from_date || q.to_date) {
      where.scheduled_at = {};
      if (q.from_date) where.scheduled_at.gte = new Date(`${q.from_date}T00:00:00`);
      if (q.to_date) where.scheduled_at.lte = new Date(`${q.to_date}T23:59:59.999`);
    }

    const visitors = await prisma.visitor.findMany({
      where,
      orderBy: { scheduled_at: 'desc' },
    });

    return ok(res, {
      summary: { total_count, checked_in_count, checked_out_count },
      visitors: visitors.map(toApiVisitor),
    });
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    return fail(res, 'Failed to fetch visitors', 500);
  }
};

export const createVisitor = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const actorId = req.user?.sub as string;
    const prisma = getTenantPrisma(tenantId);
    const data = createVisitorSchema.parse(req.body);

    // library_id not in doc form - use tenant's first library
    const library = await prisma.library.findFirst({
      where: { tenant_id: tenantId },
      orderBy: { createdAt: 'asc' },
    });
    if (!library) return fail(res, 'No library configured for this tenant', 400, 'NO_LIBRARY');

    const visitor = await prisma.visitor.create({
      data: {
        tenant_id: tenantId,
        library_id: library.library_id,
        name: data.full_name,
        phone: data.phone_number,
        whatsapp_number: data.whatsapp_number,
        email: data.email,
        company: data.company,
        purpose: data.purpose,
        number_of_people: data.persons,
        scheduled_at: new Date(data.visit_date_time),
        notes: data.notes ?? null,
        status: 'CHECKED_IN', // doc default: checked_in
        checked_in_at: new Date(),
        created_by: actorId,
      },
    });

    return ok(res, toApiVisitor(visitor), 'Visitor saved successfully.', 201);
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    return fail(res, 'Failed to log visitor', 500);
  }
};

export const updateVisitorStatus = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const visitorId = req.params.id as string;
    const prisma = getTenantPrisma(tenantId);
    const { status } = updateVisitorStatusSchema.parse(req.body);

    const existing = await prisma.visitor.findUnique({ where: { visitor_id: visitorId } });
    if (!existing) return fail(res, 'Visitor not found', 404, 'NOT_FOUND');

    const dataToUpdate: any = { status: TO_DB_STATUS[status] };
    if (status === 'checked_in') dataToUpdate.checked_in_at = new Date();
    if (status === 'checked_out') dataToUpdate.checked_out_at = new Date();

    const visitor = await prisma.visitor.update({
      where: { visitor_id: visitorId },
      data: dataToUpdate,
    });

    return ok(res, { id: visitor.visitor_id, status }, 'Visitor status updated successfully.');
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    return fail(res, error.message || 'Failed to update visitor status', 400);
  }
};

// GET /visitors/{id} - single visitor details (doc: visitor_view_edit_delete_api.md)
export const getVisitorDetail = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const visitorId = req.params.id as string;
    const prisma = getTenantPrisma(tenantId);

    const visitor = await prisma.visitor.findFirst({
      where: { visitor_id: visitorId, tenant_id: tenantId, deleted_at: null },
    });
    if (!visitor) return fail(res, 'Visitor not found', 404, 'VISITOR_NOT_FOUND');

    return ok(res, toApiVisitorDetail(visitor), 'Visitor details fetched successfully');
  } catch (error) {
    console.error('[visitor] getVisitorDetail', error);
    return fail(res, 'Failed to fetch visitor', 500);
  }
};

// PATCH /visitors/{id} - partial edit; status changes not allowed here (use /{id}/status)
export const updateVisitor = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const visitorId = req.params.id as string;
    const prisma = getTenantPrisma(tenantId);

    const parsed = updateVisitorSchema.safeParse(req.body ?? {});
    if (!parsed.success) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(parsed.error));
    }
    const data = parsed.data;

    const existing = await prisma.visitor.findFirst({
      where: { visitor_id: visitorId, tenant_id: tenantId, deleted_at: null },
    });
    if (!existing) return fail(res, 'Visitor not found', 404, 'VISITOR_NOT_FOUND');

    // Merged record validation (conditional other_purpose rule)
    const mergedPurpose = data.purpose ?? existing.purpose;
    const mergedOther = data.other_purpose ?? existing.other_purpose;
    if (mergedPurpose === 'Other' && !mergedOther) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [
        { field: 'other_purpose', message: 'other_purpose is required when purpose is Other' },
      ]);
    }

    const updateData: any = {};
    if (data.full_name !== undefined) updateData.name = data.full_name;
    if (data.phone_number !== undefined) updateData.phone = data.phone_number;
    if (data.whatsapp_number !== undefined) updateData.whatsapp_number = data.whatsapp_number;
    if (data.email !== undefined) updateData.email = data.email;
    if (data.purpose !== undefined) updateData.purpose = data.purpose;
    if (data.company !== undefined) updateData.company = data.company;
    if (data.persons !== undefined) updateData.number_of_people = data.persons;
    if (data.visit_date_time !== undefined) updateData.scheduled_at = new Date(data.visit_date_time);
    if (data.notes !== undefined) updateData.notes = data.notes;
    // other_purpose: supplied wins; purpose turning non-Other clears it
    if (data.other_purpose !== undefined) updateData.other_purpose = data.other_purpose;
    else if (data.purpose !== undefined && data.purpose !== 'Other') updateData.other_purpose = null;

    if (Object.keys(updateData).length === 0) {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', [
        { field: 'body', message: 'At least one field is required' },
      ]);
    }

    const visitor = await prisma.visitor.update({
      where: { visitor_id: visitorId },
      data: updateData,
    });

    const { created_at: _omit, ...detail } = toApiVisitorDetail(visitor);
    return ok(res, detail, 'Visitor updated successfully.');
  } catch (error: any) {
    if (error.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED', zodFieldErrors(error));
    }
    console.error('[visitor] updateVisitor', error);
    return fail(res, 'Failed to update visitor', 500);
  }
};

// DELETE /visitors/{id} - soft delete; blocked while checked_in (doc recommendation)
export const deleteVisitor = async (req: Request, res: Response) => {
  try {
    const tenantId = req.tenantId!;
    const visitorId = req.params.id as string;
    const prisma = getTenantPrisma(tenantId);

    const existing = await prisma.visitor.findFirst({
      where: { visitor_id: visitorId, tenant_id: tenantId, deleted_at: null },
    });
    if (!existing) return fail(res, 'Visitor not found', 404, 'VISITOR_NOT_FOUND');

    if (existing.status === 'CHECKED_IN') {
      return fail(
        res,
        'Visitor is currently checked in; check out before deleting',
        409,
        'VISITOR_CHECKED_IN'
      );
    }

    await prisma.visitor.update({
      where: { visitor_id: visitorId },
      data: { deleted_at: new Date() },
    });

    return ok(res, { id: visitorId, deleted: true }, 'Visitor deleted successfully.');
  } catch (error) {
    console.error('[visitor] deleteVisitor', error);
    return fail(res, 'Failed to delete visitor', 500);
  }
};
