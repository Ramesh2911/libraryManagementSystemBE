# SmartLibrary – Expense Management API Documentation

**Module:** Expense Management  
**Base path (proposed):** `/api/v1/expenses`  
**Roles:** Owner and Coordinator  
**Authentication:** All endpoints should require `Authorization: Bearer <JWT>`

> **API status:** This document is based on the current Flutter Expenses UI and providers. The current project does not contain an Expenses API integration. All endpoint paths and JSON contracts below are proposals for backend implementation, not verified existing Swagger endpoints.

---

## 1. Current Flutter Expense Form

The current Add Expense screen/provider collects:

| UI field | Current source | Required / notes |
|---|---|---|
| Amount | `amountController` | Amount entered by user; current provider has a demo default of `1250` |
| Category | Built-in or custom category selection | Required for a meaningful expense record |
| Payment Mode | `PaymentMode` | UPI / GPay, Cash, Card, Bank Transfer |
| Date | Date picker | Current provider has a demo default date |
| Notes / Description | `notesController` | Optional description |
| Receipt | `_receiptPath` | Local path is stored; actual file picker/upload is not implemented in the provider |

### Built-in categories in Add Expense

The current Add Expense provider defines:

- `Electricity & Power`
- `Rent`
- `WiFi / Internet`
- `Stationery`
- `Maintenance`

The Add Expense provider also supports adding, selecting, and deleting custom category names locally. These custom categories are not currently persisted to a backend.

### Payment modes

| UI label | Suggested API value |
|---|---|
| UPI / GPay | `upi` |
| Cash | `cash` |
| Card | `card` |
| Bank Transfer | `bank_transfer` |

### Important UI note

The Manage Expenses screen uses its own filter enum:

- All
- Rent
- Stationery
- WiFi & Power
- Other

The current list model does not retain a separate custom category name or category ID. Backend should return a category ID and category name so custom categories can be displayed and filtered correctly.

---

## 2. Proposed Expense Data Model

Use a stable unique `id` for each expense. Store monetary values as decimal numbers or integer minor units consistently; do not use floating-point arithmetic for financial calculations.

| JSON field | Type | Required | Description |
|---|---|---:|---|
| `id` | string | Response | Unique expense ID |
| `amount` | number | Yes | Expense amount; must be greater than zero |
| `category_id` | string | Recommended | Category ID |
| `category_name` | string | Yes | Built-in or custom category name |
| `payment_method` | string | Yes | `upi`, `cash`, `card`, `bank_transfer` |
| `expense_date` | string (date-time) | Yes | Expense date/time in ISO-8601 |
| `description` | string | No | Notes / expense description |
| `receipt_url` | string or null | Response | Uploaded receipt URL |
| `created_by` | string | Response | User who created the expense |
| `created_at` | string (date-time) | Response | Creation timestamp |
| `updated_at` | string (date-time) | Response | Last update timestamp |

Suggested category records should also include `id`, `name`, `is_custom`, and `is_active`.

---

## 3. Create Expense

**Method:** `POST`  
**Proposed endpoint:** `/api/v1/expenses`  
**Flutter action:** Add Expense → Save

### Request headers

```http
Authorization: Bearer <JWT>
Content-Type: application/json
Accept: application/json
```

### Request body

```json
{
  "amount": 1250,
  "category_name": "Electricity & Power",
  "payment_method": "upi",
  "expense_date": "2026-11-30T16:30:00+05:30",
  "description": "Electricity bill for Room 2 (A/C Zone)"
}
```

If the backend uses category IDs, send `category_id` instead of relying on `category_name`:

```json
{
  "amount": 1250,
  "category_id": "category_electricity",
  "payment_method": "upi",
  "expense_date": "2026-11-30T16:30:00+05:30",
  "description": "Electricity bill for Room 2 (A/C Zone)"
}
```

Choose one category contract and document it consistently. The recommended approach is `category_id` in writes and both `category_id` and `category_name` in responses.

### Success response – proposed (`201 Created`)

```json
{
  "success": true,
  "statusCode": 201,
  "message": "Expense created successfully",
  "data": {
    "id": "expense_123",
    "amount": 1250,
    "category_id": "category_electricity",
    "category_name": "Electricity & Power",
    "payment_method": "upi",
    "expense_date": "2026-11-30T16:30:00+05:30",
    "description": "Electricity bill for Room 2 (A/C Zone)",
    "receipt_url": null,
    "created_at": "2026-11-30T16:31:00+05:30",
    "updated_at": "2026-11-30T16:31:00+05:30"
  },
  "timestamp": "2026-11-30T16:31:00+05:30"
}
```

### Validation

- `amount`: required, numeric, greater than `0`.
- `category_id` or `category_name`: required according to the agreed category contract.
- `payment_method`: required; one of `upi`, `cash`, `card`, `bank_transfer`.
- `expense_date`: required, valid ISO-8601 date-time.
- `description`: optional string.
- Receipt upload should use the separate upload endpoint described below.

---

## 4. Get Expenses List

**Method:** `GET`  
**Proposed endpoint:** `/api/v1/expenses`  
**Flutter screen:** Manage Expenses

### Query parameters

| Parameter | Type | Required | Description |
|---|---|---:|---|
| `search` | string | No | Search by category/title or description |
| `category_id` | string | No | Filter by category ID |
| `category` | string | No | Alternative category name filter, if backend does not use IDs |
| `payment_method` | string | No | `upi`, `cash`, `card`, `bank_transfer` |
| `period` | string | No | `all`, `today`, `this_week`, `this_month`, `custom` |
| `from_date` | string (`YYYY-MM-DD`) | No | Start date, inclusive |
| `to_date` | string (`YYYY-MM-DD`) | No | End date, inclusive |
| `page` | integer | No | Page number |
| `limit` | integer | No | Page size |

For `period=custom`, send both `from_date` and `to_date`. For `period=all`, omit the date range.

### Example request

```http
GET /api/v1/expenses?period=this_month&category_id=category_rent&page=1&limit=20
```

Search example:

```http
GET /api/v1/expenses?search=electricity
```

### Success response – proposed (`200 OK`)

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expenses fetched successfully",
  "data": {
    "items": [
      {
        "id": "expense_123",
        "amount": 1250,
        "category_id": "category_electricity",
        "category_name": "Electricity & Power",
        "payment_method": "upi",
        "expense_date": "2026-11-30T16:30:00+05:30",
        "description": "Electricity bill for Room 2 (A/C Zone)",
        "receipt_url": null,
        "created_at": "2026-11-30T16:31:00+05:30",
        "updated_at": "2026-11-30T16:31:00+05:30"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 1,
      "total_pages": 1
    }
  },
  "timestamp": "2026-11-30T16:35:00+05:30"
}
```

The current Manage Expenses screen groups entries by date and displays category/title, description, time, payment method, and amount. The API should return enough information for those fields.

---

## 5. Expense Summary

**Method:** `GET`  
**Proposed endpoint:** `/api/v1/expenses/summary`

The current UI displays:

- Total Spend
- Cash Total
- Online Total
- Budget progress
- Number of entries

### Query parameters

| Parameter | Type | Required | Description |
|---|---|---:|---|
| `period` | string | No | `all`, `today`, `this_week`, `this_month`, `custom` |
| `from_date` | string | No | Custom period start date |
| `to_date` | string | No | Custom period end date |

### Example request

```http
GET /api/v1/expenses/summary?period=this_month
```

### Success response – proposed

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expense summary fetched successfully",
  "data": {
    "total_spend": 14250,
    "cash_total": 850,
    "online_total": 13400,
    "total_entries": 5,
    "budget_amount": 20000,
    "spent_percentage": 71.25
  },
  "timestamp": "2026-11-30T16:35:00+05:30"
}
```

**Budget note:** The current Flutter screen uses a hardcoded budget of ₹20,000. Backend should confirm whether budget is configurable per library and provide it through this response. Do not treat ₹20,000 as a confirmed business rule.

Cash total should include `cash`. Online total should include the agreed non-cash methods (`upi`, `card`, `bank_transfer`).

---

## 6. View One Expense

**Method:** `GET`  
**Proposed endpoint:** `/api/v1/expenses/{id}`

### Example request

```http
GET /api/v1/expenses/expense_123
Authorization: Bearer <JWT>
```

### Success response – proposed

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expense details fetched successfully",
  "data": {
    "id": "expense_123",
    "amount": 1250,
    "category_id": "category_electricity",
    "category_name": "Electricity & Power",
    "payment_method": "upi",
    "expense_date": "2026-11-30T16:30:00+05:30",
    "description": "Electricity bill for Room 2 (A/C Zone)",
    "receipt_url": null,
    "created_at": "2026-11-30T16:31:00+05:30",
    "updated_at": "2026-11-30T16:31:00+05:30"
  },
  "timestamp": "2026-11-30T16:35:00+05:30"
}
```

---

## 7. Edit Expense

**Method:** `PATCH`  
**Proposed endpoint:** `/api/v1/expenses/{id}`

All editable fields are optional, but at least one field must be supplied.

### Request body example

```json
{
  "amount": 1400,
  "category_id": "category_electricity",
  "payment_method": "bank_transfer",
  "expense_date": "2026-11-30T16:30:00+05:30",
  "description": "Updated electricity bill amount for Room 2"
}
```

### Success response – proposed

Return the updated expense object using the same structure as View One Expense, with:

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expense updated successfully",
  "data": {
    "id": "expense_123",
    "amount": 1400,
    "category_id": "category_electricity",
    "category_name": "Electricity & Power",
    "payment_method": "bank_transfer",
    "expense_date": "2026-11-30T16:30:00+05:30",
    "description": "Updated electricity bill amount for Room 2",
    "receipt_url": null
  }
}
```

---

## 8. Delete Expense

**Method:** `DELETE`  
**Proposed endpoint:** `/api/v1/expenses/{id}`

### Example request

```http
DELETE /api/v1/expenses/expense_123
Authorization: Bearer <JWT>
```

### Success response – proposed

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expense deleted successfully",
  "data": {
    "id": "expense_123",
    "deleted": true
  },
  "timestamp": "2026-11-30T16:40:00+05:30"
}
```

Recommended: use soft delete for audit/history. Exclude deleted expenses from normal list, totals, and summary unless an audit endpoint is explicitly requested.

---

## 9. Expense Categories

The Add Expense provider currently contains five built-in categories and a local-only custom category list. The Manage Expenses screen filters by All, Rent, Stationery, WiFi & Power, and Other. The backend should provide one consistent category list for both screens.

### 9.1 Get Categories

**Method:** `GET`  
**Proposed endpoint:** `/api/v1/expense-categories`

### Success response – proposed

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Expense categories fetched successfully",
  "data": [
    {
      "id": "category_electricity",
      "name": "Electricity & Power",
      "is_custom": false,
      "is_active": true
    },
    {
      "id": "category_rent",
      "name": "Rent",
      "is_custom": false,
      "is_active": true
    },
    {
      "id": "category_wifi",
      "name": "WiFi / Internet",
      "is_custom": false,
      "is_active": true
    },
    {
      "id": "category_stationery",
      "name": "Stationery",
      "is_custom": false,
      "is_active": true
    },
    {
      "id": "category_maintenance",
      "name": "Maintenance",
      "is_custom": false,
      "is_active": true
    }
  ]
}
```

### 9.2 Add Custom Category

**Method:** `POST`  
**Proposed endpoint:** `/api/v1/expense-categories`

Request:

```json
{
  "name": "Cleaning Supplies"
}
```

Success response – proposed:

```json
{
  "success": true,
  "statusCode": 201,
  "message": "Expense category created successfully",
  "data": {
    "id": "category_cleaning",
    "name": "Cleaning Supplies",
    "is_custom": true,
    "is_active": true
  }
}
```

### 9.3 Delete Custom Category

**Method:** `DELETE`  
**Proposed endpoint:** `/api/v1/expense-categories/{id}`

Suggested behavior:
- Only allow deletion of custom categories.
- Do not permanently remove a category already referenced by expenses; deactivate it or reject deletion with a clear message.
- Built-in categories should not be deletable from the client.

---

## 10. Receipt Upload

The current provider has a `receiptPath` state and `setReceipt(path)` method, but no actual picker or upload service is implemented. The following is a proposed backend contract.

**Method:** `POST`  
**Proposed endpoint:** `/api/v1/expenses/{id}/receipt`  
**Content-Type:** `multipart/form-data`

Form field:

| Field | Type | Required | Description |
|---|---|---:|---|
| `file` | file | Yes | Receipt image or PDF |

### Success response – proposed

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Receipt uploaded successfully",
  "data": {
    "expense_id": "expense_123",
    "receipt_url": "https://example.com/receipts/expense_123.pdf"
  }
}
```

Backend should specify allowed file types and maximum file size. The Flutter app should upload the file bytes, not the local device file path string.

If the receipt must be uploaded during expense creation, backend may instead support a multipart `POST /api/v1/expenses` request. Choose and document one approach.

---

## 11. Error Response Format

Use a consistent response envelope and return field-level validation details.

### Validation error – proposed (`400 Bad Request`)

```json
{
  "success": false,
  "statusCode": 400,
  "message": "Validation failed",
  "code": "VALIDATION_FAILED",
  "errors": [
    {
      "field": "amount",
      "message": "Amount must be greater than zero"
    }
  ],
  "timestamp": "2026-11-30T16:40:00+05:30"
}
```

### Not found – proposed (`404 Not Found`)

```json
{
  "success": false,
  "statusCode": 404,
  "message": "Expense not found",
  "code": "EXPENSE_NOT_FOUND",
  "timestamp": "2026-11-30T16:40:00+05:30"
}
```

---

## 12. Role, Library and Security Rules

- Owner and Coordinator should use shared endpoints; do not create duplicate role-specific routes.
- Every expense and custom category must be scoped to the correct library/tenant.
- Backend must derive user identity and permissions from the JWT.
- If a user can access multiple libraries, support a documented `libraryId` query/body field or derive the active library from authenticated context. Confirm the preferred contract with the backend team.
- Validate that the selected category belongs to the caller's library or is an available built-in category.
- Enforce permissions for create, edit, delete, category management, and receipt upload on the backend.

---

## 13. UI-to-API Mapping

| Current UI feature | Proposed API |
|---|---|
| Save Expense | `POST /api/v1/expenses` |
| Manage Expenses list | `GET /api/v1/expenses` |
| Search expenses | `GET /api/v1/expenses?search=...` |
| Filter by date | `GET /api/v1/expenses?period=...` or `from_date` / `to_date` |
| Filter by category | `GET /api/v1/expenses?category_id=...` |
| Summary totals | `GET /api/v1/expenses/summary` |
| View expense | `GET /api/v1/expenses/{id}` |
| Edit expense | `PATCH /api/v1/expenses/{id}` |
| Delete expense | `DELETE /api/v1/expenses/{id}` |
| Load categories | `GET /api/v1/expense-categories` |
| Add custom category | `POST /api/v1/expense-categories` |
| Delete custom category | `DELETE /api/v1/expense-categories/{id}` |
| Upload receipt | `POST /api/v1/expenses/{id}/receipt` |

---

## 14. Current Project Gaps Confirmed from Flutter Code

1. `AddExpenseProvider.save()` currently waits for 500 ms and displays a success message; it does not call an API.
2. `ExpensesProvider` currently stores five hardcoded demo expense records in memory.
3. Date and category filters operate on the local demo list.
4. Summary values are calculated from local demo records.
5. The budget value of ₹20,000 is hardcoded in the Manage Expenses UI/provider.
6. Custom categories are held in a local list and are not persisted.
7. Receipt state stores a local path only; actual file selection/upload is not wired in the provider.
8. The current `ExpenseItem` model does not include an expense ID, category ID/name pair, or receipt URL, which should be added when API integration is implemented.
9. Edit and Delete actions are not present in the current Manage Expenses list code inspected.

---

## 15. Backend Confirmation Checklist

Please confirm these before implementation:

- [ ] Confirm the base path and whether `/api/v1` matches the backend convention.
- [ ] Confirm the expense create/list/view/edit/delete routes.
- [ ] Confirm whether categories are global, per library, or both.
- [ ] Confirm the exact category write contract: `category_id` or `category_name`.
- [ ] Confirm accepted payment method enum values.
- [ ] Confirm amount precision and currency handling.
- [ ] Confirm date-time timezone requirements.
- [ ] Confirm budget source and whether budget is configurable per library.
- [ ] Confirm receipt upload content types, size limits, and storage response.
- [ ] Confirm pagination format.
- [ ] Confirm Owner and Coordinator permissions.
- [ ] Publish the final endpoints and schemas in Live Swagger.

**Do not treat the proposed routes and payloads as existing backend APIs until they are confirmed in Swagger.**
