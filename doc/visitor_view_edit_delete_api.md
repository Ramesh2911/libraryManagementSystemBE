# Visitor Management API – View, Edit & Delete

**Base URL:** `https://librarymanagementsystembe-tf9i.onrender.com`  
**Base path:** `/api/v1/visitors`  
**Access:** Owner and Coordinator (shared endpoints)  
**Authentication:** All endpoints require `Authorization: Bearer <JWT>`

> **Important:** The endpoints in this document are proposed additions. They were not present in the Swagger screenshots shared so far. Backend must implement and publish them in Swagger before Flutter integration.

---

## 1. View a Single Visitor

Retrieve the complete details of one visitor by ID.

**Method:** `GET`  
**Endpoint:** `/api/v1/visitors/{id}`

### Path parameter

| Name | Type | Required | Description |
|---|---|---:|---|
| `id` | string | Yes | Visitor ID returned by the Create Visitor or Visitors List API |

### Example request

```http
GET /api/v1/visitors/3fa85f64-5717-4562-b3fc-2c963f66afa6
Authorization: Bearer <JWT>
Accept: application/json
```

### Success response – proposed (`200 OK`)

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Visitor details fetched successfully",
  "data": {
    "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
    "full_name": "Rahul Sharma",
    "phone_number": "+91 98765 43210",
    "whatsapp_number": "+91 98765 43210",
    "email": "rahul.sharma@example.com",
    "purpose": "Study / Workspace Visit",
    "other_purpose": null,
    "company": "Self / Student",
    "persons": 1,
    "visit_date_time": "2026-11-30T10:30:00+05:30",
    "notes": "Interested in a quiet study area.",
    "status": "checked_in",
    "created_at": "2026-11-30T10:20:00+05:30",
    "updated_at": "2026-11-30T10:20:00+05:30"
  },
  "timestamp": "2026-11-30T10:30:00+05:30"
}
```

### Expected behavior
- Return all visitor fields, including `whatsapp_number`, `notes`, and `other_purpose` when supported.
- Only return a visitor belonging to the authenticated user's authorized library/tenant.
- Return `404` if the visitor does not exist or is not accessible to the caller.

---

## 2. Edit / Update Visitor

Update an existing visitor's information.

**Method:** `PATCH`  
**Endpoint:** `/api/v1/visitors/{id}`

Use `PATCH` so the client can update only the fields that changed. The existing status endpoint remains separate:

`PATCH /api/v1/visitors/{id}/status`

### Path parameter

| Name | Type | Required | Description |
|---|---|---:|---|
| `id` | string | Yes | Visitor ID |

### Request body

All fields below are optional for a partial update. At least one editable field must be supplied.

| Field | Type | Validation |
|---|---|---|
| `full_name` | string | Non-empty when supplied |
| `phone_number` | string | Valid phone number when supplied |
| `whatsapp_number` | string | Valid phone number when supplied |
| `email` | string | Valid email when supplied |
| `purpose` | string | One of the supported purpose values |
| `other_purpose` | string | Required when `purpose` is `Other`; backend must add this field to its schema |
| `company` | string | Non-empty when supplied |
| `persons` | integer | Minimum `1` |
| `visit_date_time` | string, date-time | ISO-8601 with timezone offset |
| `notes` | string | Optional |

Supported `purpose` values:

- `Study / Workspace Visit`
- `Meeting`
- `Enquiry`
- `Admission Enquiry`
- `Parent Visit`
- `Other`

Do not allow the regular edit endpoint to change `status`. Use the dedicated status endpoint for check-in/check-out.

### Example request

```http
PATCH /api/v1/visitors/3fa85f64-5717-4562-b3fc-2c963f66afa6
Authorization: Bearer <JWT>
Content-Type: application/json
```

```json
{
  "full_name": "Rahul Sharma",
  "phone_number": "+91 98765 43210",
  "whatsapp_number": "+91 98765 43210",
  "email": "rahul.sharma@example.com",
  "purpose": "Other",
  "other_purpose": "Discussing a group study room",
  "company": "Self / Student",
  "persons": 2,
  "visit_date_time": "2026-11-30T11:00:00+05:30",
  "notes": "Updated visitor information."
}
```

### Success response – proposed (`200 OK`)

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Visitor updated successfully",
  "data": {
    "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
    "full_name": "Rahul Sharma",
    "phone_number": "+91 98765 43210",
    "whatsapp_number": "+91 98765 43210",
    "email": "rahul.sharma@example.com",
    "purpose": "Other",
    "other_purpose": "Discussing a group study room",
    "company": "Self / Student",
    "persons": 2,
    "visit_date_time": "2026-11-30T11:00:00+05:30",
    "notes": "Updated visitor information.",
    "status": "checked_in",
    "updated_at": "2026-11-30T10:45:00+05:30"
  },
  "timestamp": "2026-11-30T10:45:00+05:30"
}
```

### Expected behavior
- Update only the fields included in the request.
- Preserve omitted fields.
- Validate the full resulting record, including the conditional `other_purpose` rule.
- Do not change the visitor's check-in/check-out status through this endpoint.
- Return `404` if the visitor is not found or is inaccessible.
- Return `400` with field-level validation details if supplied values are invalid.

---

## 3. Delete Visitor

Delete a visitor record.

**Method:** `DELETE`  
**Endpoint:** `/api/v1/visitors/{id}`

### Path parameter

| Name | Type | Required | Description |
|---|---|---:|---|
| `id` | string | Yes | Visitor ID |

### Example request

```http
DELETE /api/v1/visitors/3fa85f64-5717-4562-b3fc-2c963f66afa6
Authorization: Bearer <JWT>
Accept: application/json
```

### Success response – proposed (`200 OK`)

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Visitor deleted successfully",
  "data": {
    "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
    "deleted": true
  },
  "timestamp": "2026-11-30T10:50:00+05:30"
}
```

### Recommended deletion behavior
- Prefer **soft delete** (`deleted_at` or equivalent) so visitor history/audit records can be retained.
- Exclude deleted visitors from the normal `GET /api/v1/visitors` list and summary counts.
- Check tenant/library ownership and the caller's delete permission on the backend.
- Return `404` if the visitor does not exist or is not accessible.
- Define whether deletion is allowed for both `checked_in` and `checked_out` visitors. Recommended: do not allow deletion while the visitor is currently `checked_in`; require checkout first.

---

## 4. Error response format

Please use the same response envelope style as the existing Swagger API and include field-level details for validation errors.

### Validation error – proposed (`400 Bad Request`)

```json
{
  "success": false,
  "statusCode": 400,
  "message": "Validation failed",
  "code": "VALIDATION_FAILED",
  "errors": [
    {
      "field": "email",
      "message": "Enter a valid email address"
    }
  ],
  "timestamp": "2026-11-30T10:50:00+05:30"
}
```

### Not found – proposed (`404 Not Found`)

```json
{
  "success": false,
  "statusCode": 404,
  "message": "Visitor not found",
  "code": "VISITOR_NOT_FOUND",
  "timestamp": "2026-11-30T10:50:00+05:30"
}
```

### Permission error – proposed (`403 Forbidden`)

```json
{
  "success": false,
  "statusCode": 403,
  "message": "You do not have permission to perform this action",
  "code": "FORBIDDEN",
  "timestamp": "2026-11-30T10:50:00+05:30"
}
```

---

## 5. Existing visitor endpoints – keep unchanged

These endpoints were shown in the Swagger details shared for the current Visitor module:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/v1/visitors` | List, search, filters, and status summary |
| `POST` | `/api/v1/visitors` | Create visitor; initial status defaults to `checked_in` |
| `PATCH` | `/api/v1/visitors/{id}/status` | Check in / check out |

The new endpoints proposed in this document are:

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/v1/visitors/{id}` | View one visitor's complete details |
| `PATCH` | `/api/v1/visitors/{id}` | Edit visitor information |
| `DELETE` | `/api/v1/visitors/{id}` | Delete visitor |

---

## 6. Backend implementation checklist

- [ ] Add `GET /api/v1/visitors/{id}` to Swagger.
- [ ] Add `PATCH /api/v1/visitors/{id}` to Swagger.
- [ ] Add `DELETE /api/v1/visitors/{id}` to Swagger.
- [ ] Confirm whether deletion is soft delete or permanent delete.
- [ ] Confirm whether a currently checked-in visitor can be deleted.
- [ ] Enforce Owner/Coordinator permissions and tenant/library scoping.
- [ ] Keep the existing status update endpoint separate from regular edit.
- [ ] Return the created/updated visitor object in the documented response envelope.
- [ ] Return field-level validation errors.
- [ ] Confirm and document the `other_purpose` field for the `Other` purpose option.

**Flutter integration should start after backend confirms and publishes these routes in Swagger.**
