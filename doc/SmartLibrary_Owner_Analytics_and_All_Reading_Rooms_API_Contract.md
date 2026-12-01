# SmartLibrary Owner Analytics & All Reading Rooms — Backend API Contract

**Document purpose:** Backend handoff for making the Owner **Analytics** screen and **All Reading Rooms** overview screen data-driven, including direct Excel download from the **Balance Summary** button.

**Frontend source reviewed:** `lib/features/common/analytics/` and `lib/features/common/all_reading_rooms_analytics/` from the supplied `lib.zip`.

**Important:** The endpoints and JSON contracts below are proposed API contracts for backend implementation. They are not claims that these routes already exist in the deployed backend. Backend developer should confirm/adjust route naming before implementation.

---

## 1. Scope and current frontend findings

The app has shared Analytics and All Reading Rooms screens that accept a `UserRole`. Coordinator also uses these shared screens, but this handoff is specifically for the **Owner flow**. Owner data must be scoped to all branches/reading rooms that belong to the authenticated owner. Do not return another owner's data.

### 1.1 Owner Analytics screen

File: `lib/features/common/analytics/ui/analytics_screen.dart`

The screen currently displays:

1. Period/date filter row
2. Financial Overview
   - Total Revenue
   - Total Expenses
   - Net Profit
3. Owner-only **All Rooms Overview** navigation action
4. Revenue chart and period comparison
5. Seat occupancy / floor occupancy
6. Student overview
7. Daily visits (weekly chart and average daily visits)
8. Collections
9. Overdue amount / overdue breakdown
10. Insights

The current `AnalyticsProvider` contains hard-coded/demo values for revenue chart, floor occupancy, weekly visits, metric cards and insights. Financial Overview and several widget cards also contain literal amounts. The download menu exposes **Excel, JSON and PDF**, but the provider download methods are TODOs.

### 1.2 Owner All Reading Rooms screen

Files:
- `lib/features/common/all_reading_rooms_analytics/ui/all_reading_rooms_screen.dart`
- `lib/features/common/all_reading_rooms_analytics/provider/all_reading_rooms_provider.dart`

The screen displays:

1. Overview stat cards: Total Branches, Total Students, Total Seats, Overall Occupancy
2. Combined Business Income: income, expenses, net income
3. Monthly Revenue chart
4. Branch Comparison: branch name, occupied seats, total seats, income
5. Seat Analytics
6. Student Analytics: Total Students, New This Month, Renewals, Leaving Students
7. Expense Breakdown
8. Bottom actions: **Balance Summary** and Add New Branch/Reading Room

Current provider uses demo branches (`Bhumika Room`, `Ambika Study`, `Rameshwar Peth`), demo expenses and illustrative revenue values. `totalStudents` is currently derived from occupied seats; backend must return the actual student count instead. Pending/vacant seat counts must also be supplied or defined consistently by backend rather than inferred from arbitrary demo values.

### 1.3 Required Balance Summary button change

Current behavior: tapping **Balance Summary** calls `_showBalanceSheet(context)` and opens a bottom sheet containing Combined Branch Income, Total Expenses and Net Income.

Required behavior: **remove the bottom-sheet action. Tapping Balance Summary should request and download a complete Excel (`.xlsx`) balance-sheet workbook directly.** The workbook should contain all relevant branches and detailed financial rows, not only the three summary figures.

---

## 2. Common API conventions

### Base path

Use the existing backend API base URL configured in the app, with the route prefix:

`/api/v1`

### Authentication and authorization

- All endpoints below require the existing authenticated session/token.
- Derive `ownerId` from the authenticated user on the server. Do not trust an `ownerId` supplied by the client as authorization.
- Owner endpoints return only data for branches owned by the authenticated owner.
- Enforce the existing Owner role/permission middleware.
- If a coordinator is later wired to these APIs, use a separate coordinator permission/scope policy; do not automatically expose the owner's all-branch financial data.

### Common query filters

Analytics should support:

| Parameter | Type | Meaning |
|---|---|---|
| `period` | string | `today`, `this_week`, `this_month`, `last_month`, `this_year`, `custom` |
| `fromDate` | `YYYY-MM-DD` | Start date, inclusive; required for `custom` |
| `toDate` | `YYYY-MM-DD` | End date, inclusive; required for `custom` |
| `branchIds` | comma-separated IDs | Optional branch filter; omitted means all owner branches |
| `timezone` | IANA timezone | Optional; default `Asia/Kolkata` |

Rules:
- Validate `fromDate <= toDate`.
- Use one consistent timezone for date boundaries and aggregation. Default for this deployment should be `Asia/Kolkata` unless the business has a configured timezone.
- Return the applied date range in every analytics response.
- Use the same filters/calculation rules in screen data and report exports.
- Currency values should be numeric amounts, not formatted strings. Return `currency` separately (e.g. `INR`); Flutter formats `₹` and Indian digit grouping.
- Percentages should be numeric values (e.g. `72.5`, not `"72.5%"`).
- Return zero for a real zero. Use `null` only when the value is genuinely unavailable/not applicable. Do not fabricate figures.
- Avoid calculating student count from occupied seats. Avoid double-counting a student who has multiple historical admissions/seat allocations.

### Standard error response

```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "The date range is invalid.",
    "details": {
      "fromDate": "fromDate must be before or equal to toDate"
    }
  }
}
```

Use suitable HTTP status codes: `400` validation, `401` unauthenticated, `403` forbidden, `404` missing resource, `422` business-rule validation, `500` unexpected server error.

---

## 3. API 1 — Owner Analytics overview

### Endpoint

`GET /api/v1/owner/analytics/overview`

### Purpose

One consolidated response to populate the complete Owner Analytics screen. This is preferred over many small calls because all cards/charts must reflect the same filters and same aggregation snapshot.

### Query example

`GET /api/v1/owner/analytics/overview?period=this_month&fromDate=2026-10-01&toDate=2026-10-31&timezone=Asia%2FKolkata`

For a preset period, `fromDate` and `toDate` may be omitted; backend calculates the range in the requested/business timezone and returns the applied dates.

### Success response model

```json
{
  "success": true,
  "data": {
    "meta": {
      "period": "this_month",
      "fromDate": "2026-10-01",
      "toDate": "2026-10-31",
      "timezone": "Asia/Kolkata",
      "currency": "INR",
      "generatedAt": "2026-10-26T10:30:00+05:30"
    },
    "financialOverview": {
      "totalRevenue": 128500,
      "totalExpenses": 38200,
      "netProfit": 90300,
      "previousPeriod": {
        "totalRevenue": 112500,
        "totalExpenses": 35000,
        "netProfit": 77500
      },
      "changes": {
        "revenuePercent": 14.22,
        "expensesPercent": 9.14,
        "netProfitPercent": 16.52
      }
    },
    "revenue": {
      "total": 68450,
      "comparisonPercent": 14.2,
      "comparisonLabel": "vs_previous_period",
      "series": [
        { "label": "2026-10-01", "value": 2200 },
        { "label": "2026-10-05", "value": 5100 },
        { "label": "2026-10-10", "value": 4300 },
        { "label": "2026-10-15", "value": 9200 },
        { "label": "2026-10-20", "value": 7600 },
        { "label": "2026-10-25", "value": 11800 },
        { "label": "2026-10-30", "value": 13250 }
      ]
    },
    "seats": {
      "totalSeats": 410,
      "occupiedSeats": 288,
      "vacantSeats": 122,
      "occupancyPercent": 70.24,
      "floors": [
        { "floorId": "floor_1", "floorName": "Floor 1", "totalSeats": 100, "occupiedSeats": 70, "occupancyPercent": 70.0 },
        { "floorId": "floor_2", "floorName": "Floor 2", "totalSeats": 150, "occupiedSeats": 123, "occupancyPercent": 82.0 },
        { "floorId": "floor_3", "floorName": "Floor 3", "totalSeats": 160, "occupiedSeats": 93, "occupancyPercent": 58.13 }
      ]
    },
    "students": {
      "totalStudents": 288,
      "activeStudents": 270,
      "newStudents": 24,
      "renewals": 18,
      "leavingStudents": 6,
      "previousPeriodTotal": 266,
      "changePercent": 8.27
    },
    "dailyVisits": {
      "averagePerDay": 28,
      "totalVisits": 199,
      "series": [
        { "date": "2026-10-19", "day": "Mon", "visits": 24 },
        { "date": "2026-10-20", "day": "Tue", "visits": 28 },
        { "date": "2026-10-21", "day": "Wed", "visits": 32 },
        { "date": "2026-10-22", "day": "Thu", "visits": 22 },
        { "date": "2026-10-23", "day": "Fri", "visits": 35 },
        { "date": "2026-10-24", "day": "Sat", "visits": 42 },
        { "date": "2026-10-25", "day": "Sun", "visits": 18 }
      ]
    },
    "collections": {
      "totalCollected": 54200,
      "collectionRatePercent": 79.0,
      "breakdown": [
        { "label": "Seat Fees", "amount": 42850 },
        { "label": "Admission Fees", "amount": 8500 },
        { "label": "Other", "amount": 2850 }
      ]
    },
    "overdue": {
      "totalAmount": 12850,
      "studentsCount": 12,
      "byAge": [
        { "bucket": "0_7_days", "label": "0–7 days", "amount": 4250, "studentsCount": 4 },
        { "bucket": "8_15_days", "label": "8–15 days", "amount": 5600, "studentsCount": 5 },
        { "bucket": "16_plus_days", "label": "16+ days", "amount": 3000, "studentsCount": 3 }
      ]
    },
    "insights": [
      {
        "id": "revenue_growth",
        "type": "revenue",
        "title": "Revenue Growth",
        "description": "Revenue increased compared with the previous period.",
        "value": 14.2,
        "unit": "percent",
        "direction": "up"
      },
      {
        "id": "student_growth",
        "type": "students",
        "title": "Student Growth",
        "description": "24 new students joined during this period.",
        "value": 24,
        "unit": "students",
        "direction": "up"
      },
      {
        "id": "seat_utilization",
        "type": "seats",
        "title": "Seat Utilization",
        "description": "Floor 2 currently has the highest occupancy.",
        "value": 82.0,
        "unit": "percent",
        "direction": "neutral"
      }
    ]
  }
}
```

**Important calculation notes for backend:**
- `financialOverview.totalRevenue`, `revenue.total`, and `collections.totalCollected` may represent different accounting concepts. Define them explicitly and document them. Do not make them equal merely to fit the UI.
- `totalRevenue`: recognized revenue in the selected period, according to the business accounting policy.
- `totalExpenses`: expenses posted in the selected period.
- `netProfit = totalRevenue - totalExpenses`, unless the business accounting model explicitly includes additional adjustments; if so, return the components.
- `collections.totalCollected`: actual successful payments received in the selected period, net of reversals/refunds if applicable.
- `overdue.totalAmount`: outstanding unpaid amount as of `toDate`, not simply the unpaid amount created during the selected period.
- Seat occupancy should use the same seat status definition across all endpoints.
- Student totals must count distinct students according to a clearly documented status definition.
- Daily visits should be based on attendance/check-in records. If no attendance source exists, return an empty series and `null`/zero average as agreed; do not invent visits.
- `insights` can be an empty array if no insight is available. Do not generate misleading insight text from missing data.

### UI field mapping

| UI section | Response fields |
|---|---|
| Financial Overview | `financialOverview.totalRevenue`, `totalExpenses`, `netProfit`, `changes` |
| Revenue chart | `revenue.total`, `comparisonPercent`, `series[]` |
| Seat card | `seats.totalSeats`, `occupiedSeats`, `vacantSeats`, `occupancyPercent`, `floors[]` |
| Student card | `students.totalStudents`, `activeStudents`, `newStudents`, `renewals`, `leavingStudents`, `changePercent` |
| Daily Visits | `dailyVisits.averagePerDay`, `totalVisits`, `series[]` |
| Collections | `collections.totalCollected`, `collectionRatePercent`, `breakdown[]` |
| Overdue | `overdue.totalAmount`, `studentsCount`, `byAge[]` |
| Insights | `insights[]` |

### Refresh behavior

When the user changes period or custom date range, Flutter should call this endpoint again with the selected filters. Every section must update from the same response. Show loading/error/empty states; do not leave old values appearing as if they belong to the newly selected period.

---

## 4. API 2 — Owner All Reading Rooms overview

### Endpoint

`GET /api/v1/owner/reading-rooms/overview`

### Purpose

One consolidated response for the All Reading Rooms screen. It should aggregate all reading rooms/branches owned by the logged-in owner, and return branch-level and combined values.

### Query example

`GET /api/v1/owner/reading-rooms/overview?period=this_month&fromDate=2026-10-01&toDate=2026-10-31&timezone=Asia%2FKolkata`

Optional `branchIds` may be supported if the screen later adds branch filtering. If no date filter is passed, define a stable default (recommended: current month) and return it in `meta`.

### Success response model

```json
{
  "success": true,
  "data": {
    "meta": {
      "period": "this_month",
      "fromDate": "2026-10-01",
      "toDate": "2026-10-31",
      "timezone": "Asia/Kolkata",
      "currency": "INR",
      "generatedAt": "2026-10-26T10:30:00+05:30"
    },
    "summary": {
      "totalBranches": 3,
      "totalStudents": 202,
      "totalSeats": 230,
      "occupiedSeats": 202,
      "pendingSeats": 0,
      "vacantSeats": 28,
      "occupancyPercent": 87.83
    },
    "financialSummary": {
      "totalIncome": 282900,
      "totalExpenses": 73000,
      "netIncome": 209900
    },
    "monthlyRevenue": {
      "total": 282900,
      "comparisonPercent": 12.5,
      "series": [
        { "date": "2026-10-01", "label": "1 Oct", "amount": 7200 },
        { "date": "2026-10-05", "label": "5 Oct", "amount": 12500 },
        { "date": "2026-10-10", "label": "10 Oct", "amount": 19800 },
        { "date": "2026-10-15", "label": "15 Oct", "amount": 24600 },
        { "date": "2026-10-20", "label": "20 Oct", "amount": 31200 },
        { "date": "2026-10-25", "label": "25 Oct", "amount": 35800 },
        { "date": "2026-10-30", "label": "30 Oct", "amount": 42000 }
      ]
    },
    "branches": [
      {
        "branchId": "branch_101",
        "branchName": "Bhumika Room",
        "totalSeats": 50,
        "occupiedSeats": 45,
        "pendingSeats": 0,
        "vacantSeats": 5,
        "occupancyPercent": 90.0,
        "income": 67500,
        "expenses": 18000,
        "netIncome": 49500,
        "activeStudents": 45
      },
      {
        "branchId": "branch_102",
        "branchName": "Ambika Study",
        "totalSeats": 50,
        "occupiedSeats": 42,
        "pendingSeats": 0,
        "vacantSeats": 8,
        "occupancyPercent": 84.0,
        "income": 60400,
        "expenses": 20000,
        "netIncome": 40400,
        "activeStudents": 42
      },
      {
        "branchId": "branch_103",
        "branchName": "Rameshwar Peth",
        "totalSeats": 130,
        "occupiedSeats": 115,
        "pendingSeats": 0,
        "vacantSeats": 15,
        "occupancyPercent": 88.46,
        "income": 155000,
        "expenses": 35000,
        "netIncome": 120000,
        "activeStudents": 115
      }
    ],
    "seatAnalytics": {
      "totalSeats": 230,
      "occupiedSeats": 202,
      "pendingSeats": 0,
      "vacantSeats": 28,
      "occupancyPercent": 87.83,
      "branches": [
        {
          "branchId": "branch_101",
          "branchName": "Bhumika Room",
          "totalSeats": 50,
          "occupiedSeats": 45,
          "pendingSeats": 0,
          "vacantSeats": 5,
          "occupancyPercent": 90.0
        }
      ]
    },
    "studentAnalytics": {
      "totalStudents": 202,
      "newThisMonth": 14,
      "renewals": 22,
      "leavingStudents": 4,
      "activeStudents": 198,
      "branches": [
        {
          "branchId": "branch_101",
          "branchName": "Bhumika Room",
          "totalStudents": 45,
          "newThisMonth": 3,
          "renewals": 5,
          "leavingStudents": 1
        }
      ]
    },
    "expenseBreakdown": {
      "totalExpenses": 73000,
      "items": [
        { "categoryId": "rent", "categoryName": "Rent/ Building", "amount": 18000, "percent": 24.66 },
        { "categoryId": "electricity", "categoryName": "Electricity", "amount": 25000, "percent": 34.25 },
        { "categoryId": "salary", "categoryName": "Staff Salary", "amount": 20000, "percent": 27.40 },
        { "categoryId": "maintenance", "categoryName": "Maintenance", "amount": 10000, "percent": 13.70 }
      ]
    }
  }
}
```

The sample is illustrative and its sample branch values are not intended to reconcile with any production database. In the real response, all totals and branch rows **must reconcile**. `seatAnalytics.branches` and `studentAnalytics.branches` should contain every branch (not just the abbreviated example row).

### UI field mapping

| UI section | Response fields |
|---|---|
| Top stat cards | `summary.totalBranches`, `totalStudents`, `totalSeats`, `occupancyPercent` |
| Combined Business Income | `financialSummary.totalIncome`, `totalExpenses`, `netIncome` |
| Monthly Revenue chart | `monthlyRevenue.total`, `comparisonPercent`, `series[]` |
| Branch Comparison | `branches[]`: `branchName`, `occupiedSeats`, `totalSeats`, `income` |
| Seat Analytics | `seatAnalytics` totals and branch/floor breakdown as required by the current widget |
| Student Analytics | `studentAnalytics.totalStudents`, `newThisMonth`, `renewals`, `leavingStudents` |
| Expense Breakdown | `expenseBreakdown.totalExpenses`, `items[]` |

### Required aggregation rules

1. `summary.totalStudents` must be a distinct student count, not `occupiedSeats`.
2. Define whether `occupiedSeats` means allocated seats, currently occupied seats, or seats with an active student on the report date. Use the same definition everywhere.
3. `pendingSeats + occupiedSeats + vacantSeats` must equal `totalSeats` if these are mutually exclusive states. If “pending” is not a true seat state in the business model, remove it rather than inventing a count.
4. Sum of branch income/expenses must equal the corresponding combined totals, unless the response explicitly includes unallocated/central expenses as separate fields.
5. `netIncome` should reconcile to income minus expenses according to the agreed accounting policy.
6. Expense percentages should be calculated against the returned `totalExpenses`; handle a zero denominator safely.
7. Student movement metrics must use actual admission/renewal/exit records for the selected period.
8. If the current screen needs floor-level seat occupancy, include `floors[]` under each branch or in `seatAnalytics`; each floor item should include `floorId`, `floorName`, `totalSeats`, `occupiedSeats`, `vacantSeats`, `occupancyPercent`.
9. If there are no branches or no rows, return empty arrays and zero totals, not hard-coded demo values.

---

## 5. API 3 — All Reading Rooms branch list (optional but recommended)

### Endpoint

`GET /api/v1/owner/reading-rooms`

### Purpose

Useful if the owner screen later adds branch selection, branch detail navigation, or if the backend wants to separate branch metadata from analytics.

### Response

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "branchId": "branch_101",
        "branchName": "Bhumika Room",
        "status": "active",
        "address": "Example address",
        "totalFloors": 3,
        "totalRooms": 12,
        "totalSeats": 50
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 3,
      "totalPages": 1
    }
  }
}
```

If the current Owner All Reading Rooms screen only needs the consolidated overview, API 2 is sufficient for its initial implementation; this list endpoint is not a blocker.

---

## 6. API 4 — Balance Sheet Excel export (required)

### Endpoint

`GET /api/v1/owner/reading-rooms/balance-sheet/export?format=xlsx`

### Purpose

The **Balance Summary** bottom button on All Reading Rooms must directly download a complete Excel workbook. It must not return a JSON summary and must not open a bottom sheet.

### Query parameters

| Parameter | Type | Meaning |
|---|---|---|
| `format` | string | Required; currently `xlsx` |
| `period` | string | Same period options as overview |
| `fromDate` | date | Custom range start |
| `toDate` | date | Custom range end |
| `branchIds` | comma-separated IDs | Optional branch filter |
| `timezone` | string | Default `Asia/Kolkata` |

Example:

`GET /api/v1/owner/reading-rooms/balance-sheet/export?format=xlsx&period=this_month&fromDate=2026-10-01&toDate=2026-10-31&timezone=Asia%2FKolkata`

### Successful response

Return the **raw XLSX binary file**, not JSON/base64.

Headers:

```http
HTTP/1.1 200 OK
Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
Content-Disposition: attachment; filename="SmartLibrary_Balance_Sheet_2026-10.xlsx"
Cache-Control: no-store
```

### Required workbook sheets

1. **Executive Summary**
   - Owner/business name
   - Report period and generated timestamp
   - Total branches
   - Total income/revenue
   - Total expenses
   - Net income/profit
   - Outstanding dues
   - Deposits held (if tracked)

2. **Branch Summary**
   - Branch ID/name
   - Total/occupied/vacant seats
   - Active students
   - Income
   - Expenses
   - Net income

3. **Room & Seat Details**
   - Branch, floor, room, seat identifiers/names
   - Seat status
   - Current student/admission reference where permitted
   - Allocation/vacation dates as applicable

4. **Student Summary**
   - Branch
   - Student/admission reference
   - Current status
   - Fee plan
   - Amount due/paid where applicable
   - Do not expose unnecessary sensitive student fields.

5. **Fee Collections**
   - Payment date
   - Receipt/payment reference
   - Branch
   - Student/admission reference
   - Fee type
   - Payment method
   - Gross amount
   - Refund/reversal if applicable
   - Net collected amount
   - Payment status

6. **Outstanding Dues**
   - Branch
   - Student/admission reference
   - Invoice/due reference
   - Due date
   - Original amount
   - Paid amount
   - Outstanding amount
   - Aging bucket

7. **Deposits**
   - Branch
   - Student/admission reference
   - Deposit received
   - Refunds/adjustments
   - Deposit balance
   - Status

8. **Operating Expenses**
   - Date
   - Branch
   - Expense category
   - Description/reference
   - Payment method
   - Amount
   - Status

9. **Profit & Loss**
   - Branch-wise and consolidated totals
   - Revenue/income categories
   - Expense categories
   - Net profit/income
   - Any adjustments shown separately

If a sheet's source data is not tracked by the backend, do not invent rows. Either omit that sheet with an explanatory note or include it with headers and a “No data available” note. Backend should confirm which of these workbook sections are supported by its accounting data.

### Export implementation requirements

- Apply exactly the same owner scope, filters, timezone and calculation rules as the All Reading Rooms overview.
- Generate the workbook server-side and stream it as an XLSX file.
- Use a safe filename; sanitize business/branch names if included.
- Do not return a success JSON wrapper for the file response.
- For errors, return the standard JSON error body with the correct non-2xx status and `Content-Type: application/json`.
- Do not return an HTML error page to the app.
- Protect against huge exports with sensible limits/streaming/background export if needed; if asynchronous export is chosen, define a separate create/status/download flow.

### Flutter behavior expected

1. User taps **Balance Summary**.
2. Disable the button and show a loading indicator to prevent duplicate requests.
3. Call the export endpoint with the selected/current report filters.
4. Verify HTTP status and XLSX MIME type.
5. Read the filename from `Content-Disposition` (fallback to a generated filename if absent).
6. Save the bytes to an appropriate device location and offer open/share according to platform support.
7. If response is JSON/error, parse and show the backend message; do not save the error body as `.xlsx`.
8. Restore button state in `finally`, including on failure.

---

## 7. API 5 — Analytics report export (required if the Analytics download menu remains)

### Endpoint

`GET /api/v1/owner/analytics/export?format={xlsx|json|pdf}`

### Purpose

The Analytics filter row currently exposes Excel, JSON and PDF download options. If these options remain visible, each must work.

### Query parameters

Use the same filters as API 1: `period`, `fromDate`, `toDate`, `branchIds`, `timezone`; plus `format`.

### Response by format

- `format=xlsx`: raw binary with MIME `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`
- `format=pdf`: raw binary with MIME `application/pdf`
- `format=json`: JSON analytics export, e.g.

```json
{
  "success": true,
  "data": {
    "reportName": "Owner Analytics",
    "generatedAt": "2026-10-26T10:30:00+05:30",
    "filters": {
      "period": "this_month",
      "fromDate": "2026-10-01",
      "toDate": "2026-10-31",
      "timezone": "Asia/Kolkata"
    },
    "analytics": {
      "financialOverview": {},
      "revenue": {},
      "seats": {},
      "students": {},
      "dailyVisits": {},
      "collections": {},
      "overdue": {},
      "insights": []
    }
  }
}
```

For file formats, use `Content-Disposition: attachment; filename="..."`. If the backend is not implementing a format, remove/disable that option in the UI rather than leaving a no-op button.

---

## 8. Optional detail endpoints

These are not required if the two consolidated overview endpoints return all fields the screens need. Add them only if the product needs drill-down pages or pagination.

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/v1/owner/reading-rooms/{branchId}/overview` | One branch's detailed overview |
| `GET` | `/api/v1/owner/reading-rooms/{branchId}/seats/analytics` | Branch/floor/room seat details |
| `GET` | `/api/v1/owner/reading-rooms/{branchId}/students/analytics` | Student counts and movement |
| `GET` | `/api/v1/owner/reading-rooms/{branchId}/expenses` | Paginated expense transactions |
| `GET` | `/api/v1/owner/reading-rooms/{branchId}/collections` | Paginated payment/collection transactions |

For paginated list endpoints, use a consistent response:

```json
{
  "success": true,
  "data": {
    "items": [],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 0,
      "totalPages": 0
    }
  }
}
```

---

## 9. Data definitions backend must confirm

Before implementation, backend developer should confirm these definitions so UI numbers do not contradict each other:

1. **Revenue vs collection:** revenue recognized in the period versus cash/payment actually collected in the period.
2. **Expenses:** expense date basis, treatment of unpaid expenses, refunds and adjustments.
3. **Net income:** exact formula and any other accounting adjustments.
4. **Active student:** whether counted by active admission, active fee plan, or another business rule.
5. **New student:** first admission date within the selected period.
6. **Renewal:** a renewal transaction/admission extension within the selected period; avoid counting ordinary payments as renewals.
7. **Leaving student:** student/admission ended within the selected period.
8. **Occupied seat:** active allocation at the report's as-of date.
9. **Pending seat:** define the actual business meaning or omit this metric.
10. **Daily visits:** attendance/check-in event definition; clarify whether multiple check-ins by one student count as multiple visits.
11. **Overdue aging:** calculate age from due date as of `toDate`; define buckets and include all overdue balances.
12. **Deposits:** whether refundable deposits are liabilities and how refunds/adjustments are represented.
13. **Branch scope:** whether inactive/closed branches are included in historical reporting.
14. **Empty state:** return `0` and `[]` for genuine no-data cases; do not return demo values.

---

## 10. Reconciliation and acceptance criteria

Backend response is ready for frontend integration when all of the following are true:

- [ ] Owner Analytics endpoint returns every section required by the Analytics screen.
- [ ] Owner All Reading Rooms endpoint returns every section required by that screen.
- [ ] Changing the Analytics period/date range changes all relevant figures and chart series.
- [ ] All Reading Rooms totals reconcile with branch-level rows.
- [ ] Seat counts reconcile (`occupied + vacant + pending = total`) if those states are mutually exclusive.
- [ ] Student counts are real distinct-student counts, not derived from seats.
- [ ] Financial totals use documented definitions and reconcile.
- [ ] Revenue/collection/overdue figures are not mixed up.
- [ ] Date ranges and timezone are returned in `meta`.
- [ ] Empty datasets return valid empty arrays and zero totals.
- [ ] Owner authorization prevents cross-owner data access.
- [ ] Balance Summary tap returns an actual `.xlsx` file with the required MIME and filename headers.
- [ ] Balance Summary does not return the current bottom-sheet summary.
- [ ] Analytics Excel/PDF/JSON download options work, or unsupported options are removed/disabled.
- [ ] Error responses are machine-readable JSON and do not get saved as Excel/PDF files.

---

## 11. Recommended implementation order

1. Agree on the financial/student/seat definitions in Section 9.
2. Implement `GET /api/v1/owner/analytics/overview`.
3. Implement `GET /api/v1/owner/reading-rooms/overview`.
4. Verify totals and filters using real database data.
5. Implement `GET /api/v1/owner/reading-rooms/balance-sheet/export?format=xlsx`.
6. Implement Analytics export formats if the download menu remains.
7. Share Swagger/OpenAPI request and response examples plus sample XLSX with the Flutter developer.

**Minimum endpoints needed to make the two screens dynamic:** API 1 and API 2.  
**Additional endpoint required for the requested Balance Summary Excel behavior:** API 4.  
**Analytics download endpoint required if its Excel/JSON/PDF menu remains active:** API 5.
