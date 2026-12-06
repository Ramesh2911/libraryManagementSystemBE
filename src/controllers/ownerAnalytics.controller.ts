import { Request, Response } from 'express';
import ExcelJS from 'exceljs';
import { getTenantPrisma } from '../config/prisma';
import { ok, fail } from '../utils/response';
import {
  analyticsQuerySchema,
  balanceExportQuerySchema,
  analyticsExportQuerySchema,
} from '../validations/ownerAnalytics.validation';
import { resolvePeriod, PeriodError, ResolvedPeriod } from '../utils/period';
import { buildReportPdf } from '../utils/pdfTable';
import {
  resolveBranches,
  buildAnalyticsOverview,
  buildReadingRoomsOverview,
  buildBranchList,
  buildBalanceSheetData,
} from '../services/ownerAnalytics.service';

async function loadScope(req: Request, q: { branchIds?: string }) {
  const tenantId = req.tenantId!;
  const prisma = getTenantPrisma(tenantId);
  const rp = resolvePeriod(q as any);
  const libraries = await resolveBranches(prisma, q.branchIds ? q.branchIds.split(',').map((s) => s.trim()).filter(Boolean) : undefined);
  const libraryIds = libraries.map((l: any) => l.library_id);
  return { prisma, rp, libraries, libraryIds, tenantId };
}

function handleErr(res: Response, error: any, fallback: string) {
  if (error instanceof PeriodError) {
    return fail(res, error.message, error.status, error.code);
  }
  if (error?.name === 'ZodError') {
    return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
  }
  console.error('[ownerAnalytics]', fallback, error);
  return fail(res, fallback, 500);
}

// GET /api/v1/owner/analytics/overview
export const getAnalyticsOverview = async (req: Request, res: Response) => {
  try {
    const q = analyticsQuerySchema.parse(req.query);
    const { prisma, rp, libraryIds } = await loadScope(req, q);
    const data = await buildAnalyticsOverview(prisma, rp, libraryIds);
    return ok(res, data, 'Analytics overview fetched successfully');
  } catch (error: any) {
    return handleErr(res, error, 'Failed to fetch analytics overview');
  }
};

// GET /api/v1/owner/reading-rooms/overview
export const getReadingRoomsOverview = async (req: Request, res: Response) => {
  try {
    const q = analyticsQuerySchema.parse(req.query);
    const { prisma, rp, libraries, libraryIds } = await loadScope(req, q);
    const data = await buildReadingRoomsOverview(prisma, rp, libraryIds, libraries);
    return ok(res, data, 'Reading rooms overview fetched successfully');
  } catch (error: any) {
    return handleErr(res, error, 'Failed to fetch reading rooms overview');
  }
};

// GET /api/v1/owner/reading-rooms
export const getBranchList = async (req: Request, res: Response) => {
  try {
    const page = Math.max(1, Number(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 20));
    const { prisma, libraries } = await loadScope(req, {});
    const data = await buildBranchList(prisma, libraries, page, limit);
    return ok(res, data, 'Branch list fetched successfully');
  } catch (error: any) {
    return handleErr(res, error, 'Failed to fetch branch list');
  }
};

// GET /api/v1/owner/reading-rooms/balance-sheet/export?format=xlsx
export const exportBalanceSheet = async (req: Request, res: Response) => {
  try {
    const q = balanceExportQuerySchema.parse(req.query);
    const { prisma, rp, libraries, libraryIds } = await loadScope(req, q);
    const data = await buildBalanceSheetData(prisma, rp, libraryIds, libraries);

    const workbook = new ExcelJS.Workbook();
    workbook.creator = 'SmartLibrary';
    workbook.created = new Date();

    const currencyFmt = '#,##0.00';
    const noData = 'No data available';

    // 1. Executive Summary
    const ws1 = workbook.addWorksheet('Executive Summary');
    ws1.addRows([
      ['SmartLibrary Balance Sheet'],
      [],
      ['Report period', `${rp.fromDate} to ${rp.toDate}`],
      ['Timezone', rp.timezone],
      ['Generated at', rp.generatedAt],
      ['Currency', rp.currency],
      [],
      ['Total branches', data.overview.summary.totalBranches],
      ['Total income', data.overview.financialSummary.totalIncome],
      ['Total expenses', data.overview.financialSummary.totalExpenses],
      ['Net income', data.overview.financialSummary.netIncome],
      ['Outstanding dues', data.outstandingTotal],
      ['Deposits held', (data.depositsHeld._sum.amount ?? 0) - (data.depositsHeld._sum.refunded_amount ?? 0)],
    ]);
    ws1.getColumn(1).width = 24;
    ws1.getColumn(2).width = 40;

    // 2. Branch Summary
    const ws2 = workbook.addWorksheet('Branch Summary');
    ws2.addRow([
      'Branch ID', 'Branch name', 'Total seats', 'Occupied seats', 'Vacant seats',
      'Active students', 'Income', 'Expenses', 'Net income',
    ]);
    if (data.overview.branches.length === 0) {
      ws2.addRow([noData]);
    } else {
      for (const b of data.overview.branches) {
        ws2.addRow([
          b.branchId, b.branchName, b.totalSeats, b.occupiedSeats, b.vacantSeats,
          b.activeStudents, b.income, b.expenses, b.netIncome,
        ]);
      }
    }

    // 3. Room & Seat Details
    const ws3 = workbook.addWorksheet('Room & Seat Details');
    ws3.addRow([
      'Branch', 'Floor', 'Room', 'Seat number', 'Seat status',
      'Student', 'Allocation start', 'Allocation end',
    ]);
    if (data.seats.length === 0) {
      ws3.addRow([noData]);
    } else {
      for (const s of data.seats) {
        const a = s.assignments[0];
        ws3.addRow([
          s.room.library?.branch_name || s.room.library?.name || s.room.library_id,
          s.room.floor?.name || '',
          s.room.name || s.room.room_id,
          s.seat_number,
          s.status,
          a?.student?.name || '',
          a?.start_at ? iso(a.start_at) : '',
          a?.end_at ? iso(a.end_at) : '',
        ]);
      }
    }

    // 4. Student Summary
    const ws4 = workbook.addWorksheet('Student Summary');
    ws4.addRow([
      'Student ID', 'Name', 'Mobile', 'Status', 'Branch',
      'Fee plan', 'Amount due', 'Amount paid',
    ]);
    if (data.students.length === 0) {
      ws4.addRow([noData]);
    } else {
      for (const st of data.students) {
        const adm = st.admissions[0];
        const libId = st.seatAssignments[0]?.seat?.room?.library_id;
        const lib = libraries.find((l: any) => l.library_id === libId);
        const due = adm?.feeObligations?.reduce((s: number, o: any) => s + o.amount_due, 0) ?? 0;
        const paid = adm?.feeObligations?.reduce((s: number, o: any) => s + o.amount_paid, 0) ?? 0;
        ws4.addRow([
          st.student_id, st.name, st.mobile, st.status,
          lib ? lib.branch_name || lib.name : '',
          adm?.feePlan?.name || '', due, paid,
        ]);
      }
    }

    // 5. Fee Collections
    const ws5 = workbook.addWorksheet('Fee Collections');
    ws5.addRow([
      'Payment date', 'Payment ID', 'Student', 'Branch', 'Fee plan',
      'Method', 'Amount', 'Status',
    ]);
    if (data.payments.length === 0) {
      ws5.addRow([noData]);
    } else {
      for (const p of data.payments) {
        const libId = p.admission?.feePlan?.library_id;
        const lib = libraries.find((l: any) => l.library_id === libId);
        ws5.addRow([
          iso(p.createdAt), p.payment_id, p.student?.name || '',
          lib ? lib.branch_name || lib.name : '',
          p.admission?.feePlan?.name || '',
          p.method, p.amount, p.status,
        ]);
      }
    }

    // 6. Outstanding Dues
    const ws6 = workbook.addWorksheet('Outstanding Dues');
    ws6.addRow([
      'Due reference', 'Due date', 'Student', 'Mobile', 'Original amount',
      'Paid amount', 'Outstanding amount', 'Aging bucket', 'Billing period',
    ]);
    if (data.dues.length === 0) {
      ws6.addRow([noData]);
    } else {
      const asOf = rp.end.getTime();
      for (const d of data.dues) {
        const outstanding = d.amount_due - d.amount_paid;
        if (outstanding <= 0) continue;
        const ageDays = Math.floor((asOf - d.due_date.getTime()) / 86400000);
        const bucket = ageDays <= 7 ? '0–7 days' : ageDays <= 15 ? '8–15 days' : '16+ days';
        ws6.addRow([
          d.obligation_id, iso(d.due_date), d.student?.name || '', d.student?.mobile || '',
          d.amount_due, d.amount_paid, outstanding, bucket, d.billing_period,
        ]);
      }
    }

    // 7. Deposits
    const ws7 = workbook.addWorksheet('Deposits');
    ws7.addRow([
      'Deposit date', 'Student', 'Branch', 'Deposit type', 'Amount',
      'Refunded', 'Balance', 'Status',
    ]);
    if (data.deposits.length === 0) {
      ws7.addRow([noData]);
    } else {
      for (const dep of data.deposits) {
        const lib = libraries.find((l: any) => l.library_id === dep.library_id);
        ws7.addRow([
          iso(dep.collected_at), dep.student?.name || '',
          lib ? lib.branch_name || lib.name : '',
          dep.deposit_type, dep.amount, dep.refunded_amount,
          dep.amount - dep.refunded_amount, dep.status,
        ]);
      }
    }

    // 8. Operating Expenses
    const ws8 = workbook.addWorksheet('Operating Expenses');
    ws8.addRow([
      'Date', 'Branch', 'Category', 'Description', 'Payment method',
      'Amount', 'Status',
    ]);
    if (data.expenses.length === 0) {
      ws8.addRow([noData]);
    } else {
      for (const e of data.expenses) {
        const lib = libraries.find((l: any) => l.library_id === e.library_id);
        ws8.addRow([
          iso(e.transaction_date), lib ? lib.branch_name || lib.name : e.library_id,
          e.category, e.description || '', e.payment_method, e.amount, e.status,
        ]);
      }
    }

    // 9. Profit & Loss
    const ws9 = workbook.addWorksheet('Profit & Loss');
    ws9.addRow(['Branch', 'Income', 'Expenses', 'Net profit']);
    if (data.overview.branches.length === 0) {
      ws9.addRow([noData]);
    } else {
      for (const b of data.overview.branches) {
        ws9.addRow([b.branchName, b.income, b.expenses, b.netIncome]);
      }
      ws9.addRow([]);
      ws9.addRow([
        'Consolidated',
        data.overview.financialSummary.totalIncome,
        data.overview.financialSummary.totalExpenses,
        data.overview.financialSummary.netIncome,
      ]);
    }

    // number formats
    for (const ws of workbook.worksheets) {
      ws.eachRow((row) => {
        row.eachCell((cell) => {
          if (typeof cell.value === 'number') cell.numFmt = currencyFmt;
        });
      });
    }

    const buf = await workbook.xlsx.writeBuffer();
    const filename = `SmartLibrary_Balance_Sheet_${rp.fromDate.slice(0, 7)}.xlsx`;
    res.setHeader(
      'Content-Type',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    );
    res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
    res.setHeader('Cache-Control', 'no-store');
    return res.status(200).send(Buffer.from(buf as ArrayBuffer));
  } catch (error: any) {
    if (error?.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    if (error instanceof PeriodError) {
      return fail(res, error.message, error.status, error.code);
    }
    return fail(res, 'Failed to export balance sheet', 500);
  }
};

// GET /api/v1/owner/analytics/export?format=xlsx|json|pdf
export const exportAnalytics = async (req: Request, res: Response) => {
  try {
    const q = analyticsExportQuerySchema.parse(req.query);

    const { prisma, rp, libraryIds } = await loadScope(req, q);
    const analytics = await buildAnalyticsOverview(prisma, rp, libraryIds);

    if (q.format === 'pdf') {
      const buffer = await buildReportPdf({
        title: 'Owner Analytics',
        metaLines: [
          `Period: ${rp.period}`,
          `From: ${rp.fromDate}  To: ${rp.toDate}`,
          `Timezone: ${rp.timezone}  Currency: ${rp.currency}`,
          `Generated at: ${rp.generatedAt}`,
        ],
        sections: [
          {
            title: 'Financial Overview',
            columns: [{ label: 'Metric' }, { label: 'Current' }, { label: 'Previous' }, { label: 'Change %' }],
            rows: [
              ['Total revenue', analytics.financialOverview.totalRevenue, analytics.financialOverview.previousPeriod.totalRevenue, analytics.financialOverview.changes.revenuePercent],
              ['Total expenses', analytics.financialOverview.totalExpenses, analytics.financialOverview.previousPeriod.totalExpenses, analytics.financialOverview.changes.expensesPercent],
              ['Net profit', analytics.financialOverview.netProfit, analytics.financialOverview.previousPeriod.netProfit, analytics.financialOverview.changes.netProfitPercent],
            ],
          },
          {
            title: 'Revenue Series',
            columns: [{ label: 'Date' }, { label: 'Amount' }],
            rows: analytics.revenue.series.map((p: any) => [p.label, p.value]),
          },
          {
            title: 'Seats',
            columns: [{ label: 'Metric' }, { label: 'Value' }],
            rows: [
              ['Total seats', analytics.seats.totalSeats],
              ['Occupied seats', analytics.seats.occupiedSeats],
              ['Vacant seats', analytics.seats.vacantSeats],
              ['Occupancy %', analytics.seats.occupancyPercent],
              ...analytics.seats.floors.map((f: any) => [f.floorName, `${f.occupiedSeats}/${f.totalSeats} (${f.occupancyPercent}%)`]),
            ],
          },
          {
            title: 'Students',
            columns: [{ label: 'Metric' }, { label: 'Value' }],
            rows: [
              ['Total students', analytics.students.totalStudents],
              ['Active students', analytics.students.activeStudents],
              ['New students', analytics.students.newStudents],
              ['Renewals', analytics.students.renewals],
              ['Leaving students', analytics.students.leavingStudents],
            ],
          },
          {
            title: 'Daily Visits',
            columns: [{ label: 'Date' }, { label: 'Day' }, { label: 'Visits' }],
            rows: analytics.dailyVisits.series.map((p: any) => [p.date, p.day, p.visits]),
          },
          {
            title: 'Collections',
            columns: [{ label: 'Metric' }, { label: 'Value' }],
            rows: [
              ['Total collected', analytics.collections.totalCollected],
              ['Collection rate %', analytics.collections.collectionRatePercent],
              ...analytics.collections.breakdown.map((b: any) => [b.label, b.amount]),
            ],
          },
          {
            title: 'Overdue',
            columns: [{ label: 'Bucket' }, { label: 'Label' }, { label: 'Amount' }, { label: 'Students' }],
            rows: [
              ...analytics.overdue.byAge.map((b: any) => [b.bucket, b.label, b.amount, b.studentsCount]),
              ['', 'Total overdue', analytics.overdue.totalAmount, analytics.overdue.studentsCount],
            ],
          },
        ],
      });
      const filename = `Owner_Analytics_${rp.fromDate}_${rp.toDate}.pdf`;
      res.setHeader('Content-Type', 'application/pdf');
      res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
      res.setHeader('Cache-Control', 'no-store');
      return res.status(200).send(buffer);
    }

    if (q.format === 'json') {
      return ok(res, {
        reportName: 'Owner Analytics',
        generatedAt: rp.generatedAt,
        filters: {
          period: rp.period,
          fromDate: rp.fromDate,
          toDate: rp.toDate,
          timezone: rp.timezone,
        },
        analytics,
      }, 'Analytics export ready');
    }

    // xlsx
    const workbook = new ExcelJS.Workbook();
    workbook.creator = 'SmartLibrary';

    const meta = workbook.addWorksheet('Report Info');
    meta.addRows([
      ['Owner Analytics Export'],
      [],
      ['Period', rp.period],
      ['From', rp.fromDate],
      ['To', rp.toDate],
      ['Timezone', rp.timezone],
      ['Currency', rp.currency],
      ['Generated at', rp.generatedAt],
    ]);

    const fin = workbook.addWorksheet('Financial Overview');
    fin.addRow(['Metric', 'Current', 'Previous', 'Change %']);
    fin.addRow(['Total revenue', analytics.financialOverview.totalRevenue, analytics.financialOverview.previousPeriod.totalRevenue, analytics.financialOverview.changes.revenuePercent]);
    fin.addRow(['Total expenses', analytics.financialOverview.totalExpenses, analytics.financialOverview.previousPeriod.totalExpenses, analytics.financialOverview.changes.expensesPercent]);
    fin.addRow(['Net profit', analytics.financialOverview.netProfit, analytics.financialOverview.previousPeriod.netProfit, analytics.financialOverview.changes.netProfitPercent]);

    const rev = workbook.addWorksheet('Revenue Series');
    rev.addRow(['Date', 'Amount']);
    analytics.revenue.series.forEach((p: any) => rev.addRow([p.label, p.value]));

    const seats = workbook.addWorksheet('Seats');
    seats.addRow(['Metric', 'Value']);
    seats.addRow(['Total seats', analytics.seats.totalSeats]);
    seats.addRow(['Occupied seats', analytics.seats.occupiedSeats]);
    seats.addRow(['Vacant seats', analytics.seats.vacantSeats]);
    seats.addRow(['Occupancy %', analytics.seats.occupancyPercent]);
    seats.addRow([]);
    seats.addRow(['Floor', 'Total', 'Occupied', 'Occupancy %']);
    analytics.seats.floors.forEach((f: any) =>
      seats.addRow([f.floorName, f.totalSeats, f.occupiedSeats, f.occupancyPercent])
    );

    const studs = workbook.addWorksheet('Students');
    studs.addRow(['Metric', 'Value']);
    studs.addRow(['Total students', analytics.students.totalStudents]);
    studs.addRow(['Active students', analytics.students.activeStudents]);
    studs.addRow(['New students', analytics.students.newStudents]);
    studs.addRow(['Renewals', analytics.students.renewals]);
    studs.addRow(['Leaving students', analytics.students.leavingStudents]);

    const visits = workbook.addWorksheet('Daily Visits');
    visits.addRow(['Date', 'Day', 'Visits']);
    analytics.dailyVisits.series.forEach((p: any) => visits.addRow([p.date, p.day, p.visits]));

    const coll = workbook.addWorksheet('Collections');
    coll.addRow(['Metric', 'Value']);
    coll.addRow(['Total collected', analytics.collections.totalCollected]);
    coll.addRow(['Collection rate %', analytics.collections.collectionRatePercent]);
    coll.addRow([]);
    coll.addRow(['Category', 'Amount']);
    analytics.collections.breakdown.forEach((b: any) => coll.addRow([b.label, b.amount]));

    const od = workbook.addWorksheet('Overdue');
    od.addRow(['Bucket', 'Label', 'Amount', 'Students']);
    analytics.overdue.byAge.forEach((b: any) => od.addRow([b.bucket, b.label, b.amount, b.studentsCount]));
    od.addRow([]);
    od.addRow(['Total overdue', analytics.overdue.totalAmount]);
    od.addRow(['Students with overdue', analytics.overdue.studentsCount]);

    const buf = await workbook.xlsx.writeBuffer();
    const filename = `Owner_Analytics_${rp.fromDate}_${rp.toDate}.xlsx`;
    res.setHeader(
      'Content-Type',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    );
    res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
    res.setHeader('Cache-Control', 'no-store');
    return res.status(200).send(Buffer.from(buf as ArrayBuffer));
  } catch (error: any) {
    if (error?.name === 'ZodError') {
      return fail(res, 'Validation failed', 400, 'VALIDATION_FAILED');
    }
    if (error instanceof PeriodError) {
      return fail(res, error.message, error.status, error.code);
    }
    return fail(res, 'Failed to export analytics', 500);
  }
};

function iso(d: Date): string {
  return d.toISOString().slice(0, 10);
}
