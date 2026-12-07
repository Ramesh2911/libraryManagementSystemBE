# SmartLibrary — New Admission Backend API Documentation

## 1. Scope

This document covers only the **New Admission** flow after the user has already opened the admission screen for a student.

**Excluded from this scope**
- Add New Student screen and its APIs
- Student Create API
- Student Search API
- Any API for registering a new student

The admission screen receives the already-registered student's `studentId`, name and mobile from the previous screen. The backend must use that supplied `studentId`; it must not create or search for a student during this flow.

**Frontend files reviewed**
- `lib/features/common/student_add/admissions/ui/new_admission_screen.dart`
- `lib/features/common/student_add/admissions/provider/new_admission_provider.dart`
- `lib/features/common/student_add/admissions/model/new_admission_model.dart`
- `lib/features/common/student_add/collect_payment/ui/collect_payment_screen.dart`
- `lib/features/common/student_add/collect_payment/provider/collect_payment_provider.dart`
- `lib/features/common/library_membership/models/library_membership_models.dart`

> **Contract status:** The routes and JSON below are proposed API contracts based on the requested flow and current Flutter UI. They are not verified deployed routes. Confirm route names and database field names with the backend team.

---

## 2. Flow overview

1. Open New Admission with an existing `studentId`.
2. Get all floors for the current reading room/library.
3. Select a floor; get room types available on that floor.
4. Select a room type; get rooms matching the selected floor and room type.
5. Select a room; get its complete seat chart and each seat's availability.
6. Tap a seat; get its booking/admission details.
7. Select **Full Day** or **Half Day**. There is no Single Day option in this requested flow.
8. Get active membership plans matching the selected room type and time slot.
9. Select the start date; calculate the end date from the selected plan's duration. When the start date changes, recalculate the end date.
10. Continue to Payment; show the payment summary from the selected membership plan.
11. Select Online Payment or Cash, submit payment and persist the admission/payment result.

For a seat already occupied for one half-day session, the seat chart must expose the occupied session and the other available session. When that seat is selected, the UI automatically selects Half Day and the remaining session; the matching Half Day membership plans are then loaded.

---

## 3. Common conventions

### Base path

`/api/v1`

### Authentication and scope

- All endpoints require the existing authenticated session/token.
- Derive the owner/coordinator and permitted reading-room scope from the authenticated session and existing authorization rules.
- Do not trust a client-supplied owner ID for authorization.
- Every request must include or resolve the correct `libraryId`/reading-room context.
- The `studentId` is an existing student ID supplied by the previous screen. Validate that this student belongs to, or is permitted to take admission in, the selected library.

### Common response format

Successful JSON responses use:

```json
{
  "success": true,
  "data": {}
}
```

Errors use an appropriate non-2xx status and:

```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "The selected seat is not available.",
    "details": {}
  }
}
```

Use `400` for invalid request data, `401` for unauthenticated, `403` for forbidden, `404` for missing floor/room/seat/plan/student, `409` for a seat/slot conflict, and `422` for business-rule validation.

Dates use `YYYY-MM-DD`; timestamps use ISO 8601 with timezone. Amounts are numeric and currency is returned separately (e.g. `INR`). Do not send formatted currency strings as numeric fields.

---

## 4. API 1 — Get Floors

### Endpoint

`GET /api/v1/libraries/{libraryId}/floors`

### Purpose

Populate the **Select Floor** control with every floor configured for the selected library/reading room.

### Success response

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "floorId": "floor_01",
        "floorName": "Ground Floor",
        "floorNumber": 0,
        "status": "active"
      },
      {
        "floorId": "floor_02",
        "floorName": "First Floor",
        "floorNumber": 1,
        "status": "active"
      }
    ]
  }
}
```

Return only floors belonging to the requested library and available for admission. The UI must display the returned floors; do not hard-code Floor 1, Floor 2 or Floor 3.

---

## 5. API 2 — Get Room Types for a Floor

### Endpoint

`GET /api/v1/libraries/{libraryId}/floors/{floorId}/room-types`

### Purpose

After selecting a floor, return the room types that actually exist on that floor.

### Success response

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "roomTypeId": "room_type_ac",
        "roomType": "AC",
        "displayName": "AC",
        "roomsCount": 4
      },
      {
        "roomTypeId": "room_type_non_ac",
        "roomType": "NON_AC",
        "displayName": "Non-AC",
        "roomsCount": 3
      }
    ]
  }
}
```

The list must be based on the selected `floorId`. Do not return room types that have no rooms on that floor. When the floor changes, clear the previously selected room, seat and seat details.

---

## 6. API 3 — Get Rooms by Floor and Room Type

### Endpoint

`GET /api/v1/libraries/{libraryId}/floors/{floorId}/rooms?roomTypeId={roomTypeId}`

### Purpose

After selecting a floor and room type, return the room numbers/names belonging to that floor and type. Populate **Select Room No.**

### Success response

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "roomId": "room_101",
        "roomName": "Room 101",
        "roomNumber": "101",
        "roomTypeId": "room_type_ac",
        "roomType": "AC",
        "totalSeats": 30
      },
      {
        "roomId": "room_102",
        "roomName": "Room 102",
        "roomNumber": "102",
        "roomTypeId": "room_type_ac",
        "roomType": "AC",
        "totalSeats": 24
      }
    ]
  }
}
```

The response must contain only rooms matching both the selected floor and room type. When room type changes, clear the previous room and seat selection.

---

## 7. API 4 — Get Complete Seat Chart for a Room

### Endpoint

`GET /api/v1/libraries/{libraryId}/rooms/{roomId}/seat-chart?startDate={YYYY-MM-DD}&endDate={YYYY-MM-DD}`

### Purpose

When a room is selected, return its complete seat chart, including every seat and its current booking/availability state for the requested admission date range.

### Success response

```json
{
  "success": true,
  "data": {
    "libraryId": "library_01",
    "floorId": "floor_02",
    "roomId": "room_101",
    "roomType": "AC",
    "totalSeats": 4,
    "seats": [
      {
        "seatId": "seat_01",
        "seatNumber": "1",
        "status": "AVAILABLE",
        "canSelect": true,
        "timeSlots": {
          "fullDay": {
            "status": "AVAILABLE"
          },
          "halfDay": {
            "morning": {
              "status": "AVAILABLE",
              "startTime": "08:00",
              "endTime": "13:00"
            },
            "evening": {
              "status": "AVAILABLE",
              "startTime": "14:00",
              "endTime": "19:00"
            }
          }
        }
      },
      {
        "seatId": "seat_02",
        "seatNumber": "2",
        "status": "PARTIALLY_OCCUPIED",
        "canSelect": true,
        "timeSlots": {
          "fullDay": {
            "status": "UNAVAILABLE"
          },
          "halfDay": {
            "morning": {
              "status": "BOOKED",
              "bookingId": "booking_501",
              "startTime": "08:00",
              "endTime": "13:00",
              "studentName": "Existing Student"
            },
            "evening": {
              "status": "AVAILABLE",
              "startTime": "14:00",
              "endTime": "19:00"
            }
          }
        }
      },
      {
        "seatId": "seat_03",
        "seatNumber": "3",
        "status": "OCCUPIED",
        "canSelect": false,
        "timeSlots": {
          "fullDay": {
            "status": "BOOKED"
          },
          "halfDay": {
            "morning": {
              "status": "BOOKED"
            },
            "evening": {
              "status": "BOOKED"
            }
          }
        }
      },
      {
        "seatId": "seat_04",
        "seatNumber": "4",
        "status": "PENDING",
        "canSelect": false,
        "timeSlots": {
          "fullDay": {
            "status": "PENDING"
          },
          "halfDay": {
            "morning": {
              "status": "PENDING"
            },
            "evening": {
              "status": "PENDING"
            }
          }
        }
      }
    ]
  }
}
```

### Seat availability rules

- `AVAILABLE`: Full Day and both Half Day sessions are available.
- `PARTIALLY_OCCUPIED`: one Half Day session is booked and the other Half Day session is available. Full Day is unavailable.
- `OCCUPIED`: no requested session is available.
- `PENDING`: a pending/reserved allocation blocks the relevant session.
- The backend must calculate availability for the requested dates, not just return a permanent seat status.
- Return every seat in the room, including unavailable seats, so the UI can draw the complete chart.
- If the selected date range changes, refresh the chart because availability may change.

When a `PARTIALLY_OCCUPIED` seat is tapped, the UI should automatically select Half Day and the remaining available session. When a seat is fully occupied or blocked by a pending booking, do not allow the user to continue with that seat.

---

## 8. API 5 — Get Selected Seat Details

### Endpoint

`GET /api/v1/libraries/{libraryId}/seats/{seatId}/details?startDate={YYYY-MM-DD}&endDate={YYYY-MM-DD}`

### Purpose

When the user taps a seat number, show the complete seat details. For an occupied or partially occupied seat, show who booked it and the relevant booking/plan/time details. Do not expose unnecessary personal information.

### Success response

```json
{
  "success": true,
  "data": {
    "seatId": "seat_02",
    "seatNumber": "2",
    "roomId": "room_101",
    "roomName": "Room 101",
    "floorId": "floor_02",
    "roomType": "AC",
    "overallStatus": "PARTIALLY_OCCUPIED",
    "bookings": [
      {
        "bookingId": "booking_501",
        "studentId": "student_205",
        "studentName": "Existing Student",
        "membershipPlanName": "Monthly Half Day",
        "timeSlot": "HALF_DAY",
        "session": "MORNING",
        "startTime": "08:00",
        "endTime": "13:00",
        "startDate": "2026-11-01",
        "endDate": "2026-11-30",
        "bookingStatus": "ACTIVE",
        "paymentStatus": "PAID"
      }
    ],
    "availableSessions": [
      {
        "session": "EVENING",
        "startTime": "14:00",
        "endTime": "19:00"
      }
    ]
  }
}
```

For an available seat, return an empty `bookings` array and the available sessions. For a seat with no booking, the UI should show the normal available-seat details rather than fabricated booking information.

---

## 9. API 6 — Get Membership Plans by Room Type and Time Slot

### Endpoint

`GET /api/v1/libraries/{libraryId}/membership-plans?roomTypeId={roomTypeId}&shiftType={FULL_DAY|HALF_DAY}&status=ACTIVE`

### Purpose

After the user selects Full Day or Half Day, return all active membership plans that match both the selected room type and selected time slot.

### Success response

```json
{
  "success": true,
  "data": {
    "libraryId": "library_01",
    "roomTypeId": "room_type_ac",
    "roomType": "AC",
    "shiftType": "HALF_DAY",
    "items": [
      {
        "membershipPlanId": "plan_half_monthly",
        "name": "Half Day Monthly",
        "description": "Monthly half-day membership",
        "durationLabel": "Monthly (1 Month)",
        "durationDays": 30,
        "price": 1200,
        "currency": "INR",
        "roomType": "AC",
        "shiftType": "HALF_DAY",
        "defaultFirstInstallment": 600,
        "registrationFee": 0,
        "securityDeposit": 1000,
        "isDepositRefundable": true,
        "advanceAmount": 300,
        "benefits": [],
        "status": "ACTIVE"
      }
    ]
  }
}
```

### Requirements

- Return every active plan matching the selected room type and shift type.
- Full Day selection returns Full Day plans; Half Day selection returns Half Day plans.
- Do not return Single Day plans in this admission flow.
- The plan data must include the duration and all fee fields required by the payment summary.
- `defaultFirstInstallment` is the plan's configured first installment. If the plan has no configured value, the backend should apply the agreed business rule and return the effective amount explicitly.
- If a partially occupied seat forces Half Day and selects the remaining session automatically, call this API with `shiftType=HALF_DAY`.
- If the user changes the time slot, clear the previously selected plan and fetch the matching plan list again.

---

## 10. Date calculation rules

The selected membership plan supplies `durationDays` and `durationLabel`.

- The UI selects `startDate`.
- Calculate `endDate` from the selected plan duration using the agreed inclusive/exclusive date rule.
- If `startDate` changes, recalculate `endDate` using the same plan duration.
- Return the calculated `endDate` in the admission create response so the backend and UI use the same final dates.
- The requested flow supports Full Day and Half Day only; do not add a Single Day time-slot option.

Example: if a one-month plan is configured as an inclusive 30-day period, the backend must follow the agreed plan-duration policy consistently. The example is illustrative; the backend must define whether a month is calendar-based or a fixed number of days.

---

## 11. API 7 — Create Admission / Hold Seat and Return Payment Summary

### Endpoint

`POST /api/v1/admissions`

### Purpose

When the user taps **Continue to Payment**, validate the selected existing student, seat, time slot, membership plan and dates. Create a pending admission/temporary seat hold and return the authoritative payment summary for the Collect Payment screen.

### Request body

```json
{
  "studentId": "student_205",
  "libraryId": "library_01",
  "floorId": "floor_02",
  "roomId": "room_101",
  "seatId": "seat_02",
  "membershipPlanId": "plan_half_monthly",
  "timeSlot": "HALF_DAY",
  "session": "EVENING",
  "startDate": "2026-11-30"
}
```

`session` is required for Half Day admissions when the seat has separate morning/evening sessions. It can be omitted for Full Day.

### Success response

```json
{
  "success": true,
  "data": {
    "admissionId": "admission_9001",
    "admissionStatus": "PENDING_PAYMENT",
    "seatHold": {
      "holdId": "hold_7001",
      "expiresAt": "2026-11-30T19:00:00+05:30"
    },
    "student": {
      "studentId": "student_205",
      "studentName": "Existing Student"
    },
    "allocation": {
      "libraryId": "library_01",
      "floorId": "floor_02",
      "floorName": "First Floor",
      "roomId": "room_101",
      "roomName": "Room 101",
      "roomType": "AC",
      "seatId": "seat_02",
      "seatNumber": "2",
      "timeSlot": "HALF_DAY",
      "session": "EVENING",
      "startDate": "2026-11-30",
      "endDate": "2026-12-29"
    },
    "membership": {
      "membershipPlanId": "plan_half_monthly",
      "planName": "Half Day Monthly",
      "durationDays": 30,
      "totalMembershipPrice": 1200,
      "previouslyPaidMembershipFee": 0,
      "availableAdvanceCredit": 0,
      "remainingMembershipFee": 600
    },
    "paymentSummary": {
      "currency": "INR",
      "totalMembershipPrice": 1200,
      "firstInstallment": 600,
      "securityDeposit": 1000,
      "isDepositRefundable": true,
      "advanceAmount": 300,
      "totalPayableNow": 1900,
      "remainingMembershipBalance": 600
    }
  }
}
```

### Backend validation

- Verify that `studentId` already exists and is eligible for admission in this library.
- Verify that floor, room, room type and seat belong to the same library and selected hierarchy.
- Recheck seat/session availability at submission time to prevent double booking.
- For Half Day, reject a session that is already booked or pending.
- Verify that the membership plan is active and matches both room type and time slot.
- Calculate `endDate` and all fees on the server; do not trust client-calculated totals.
- Create a temporary seat hold with an expiry time to prevent another user from taking the seat while payment is in progress.
- If the seat/session was taken between chart load and submission, return `409 SEAT_NOT_AVAILABLE` and require the UI to refresh the seat chart.

---

## 12. API 8 — Submit Cash Payment or Initiate Online Payment

### Endpoint

`POST /api/v1/admissions/{admissionId}/payments`

### Purpose

Submit the payment selected on the Collect Payment screen. The UI supports **Online Payment** and **Cash**.

### Cash request

```json
{
  "paymentMethod": "CASH",
  "amountReceived": 1900,
  "currency": "INR"
}
```

### Cash success response

```json
{
  "success": true,
  "data": {
    "paymentId": "payment_8001",
    "admissionId": "admission_9001",
    "paymentMethod": "CASH",
    "amountReceived": 1900,
    "paymentStatus": "PAID",
    "admissionStatus": "ACTIVE",
    "receiptNumber": "SL-2026-000801",
    "remainingAmount": 0,
    "paidAt": "2026-11-30T18:45:00+05:30"
  }
}
```

### Online request

```json
{
  "paymentMethod": "ONLINE",
  "amount": 1900,
  "currency": "INR",
  "returnUrl": "smartlibrary://payment-result"
}
```

### Online initiation response

```json
{
  "success": true,
  "data": {
    "paymentId": "payment_8002",
    "admissionId": "admission_9001",
    "paymentMethod": "ONLINE",
    "paymentStatus": "INITIATED",
    "gatewayOrderId": "gateway_order_123",
    "checkoutUrl": "https://payment-gateway.example/checkout/123"
  }
}
```

The app opens the gateway checkout flow. The backend must verify the final payment using the gateway's trusted server-side callback/webhook or verification API. Do not mark an online payment as successful based only on a client callback.

### Payment rules

- Validate the received amount and selected payment method on the server.
- Cash payment may support partial payment if the business rules allow it; return `PARTIAL` and the remaining amount when applicable.
- Do not activate the admission until the required payment condition is satisfied.
- On successful payment, confirm the seat allocation and release the temporary hold into an active admission.
- On failed/cancelled/expired payment, mark the payment accordingly and release the seat hold according to the configured expiry policy.
- Use an idempotency key to prevent duplicate payment submission.

---

## 13. API 9 — Get Admission and Payment Result

### Endpoint

`GET /api/v1/admissions/{admissionId}`

### Purpose

Fetch the authoritative final admission and payment state after cash submission or online gateway verification. Use it to populate the success/receipt screen and recover from app interruptions.

### Success response

```json
{
  "success": true,
  "data": {
    "admissionId": "admission_9001",
    "admissionStatus": "ACTIVE",
    "studentId": "student_205",
    "studentName": "Existing Student",
    "libraryName": "SmartLibrary Main",
    "floorName": "First Floor",
    "roomName": "Room 101",
    "roomType": "AC",
    "seatNumber": "2",
    "timeSlot": "HALF_DAY",
    "session": "EVENING",
    "membershipPlanName": "Half Day Monthly",
    "startDate": "2026-11-30",
    "endDate": "2026-12-29",
    "payment": {
      "paymentId": "payment_8001",
      "paymentMethod": "CASH",
      "paymentStatus": "PAID",
      "amountReceived": 1900,
      "remainingAmount": 0,
      "receiptNumber": "SL-2026-000801",
      "paidAt": "2026-11-30T18:45:00+05:30"
    }
  }
}
```

Return the actual backend receipt number and status. Do not generate a receipt number in Flutter.

---

## 14. Complete API sequence

| Step | User action | API |
|---|---|---|
| 1 | Open admission screen for an already registered student | No student API |
| 2 | Load floors | `GET /libraries/{libraryId}/floors` |
| 3 | Select floor; load room types | `GET /libraries/{libraryId}/floors/{floorId}/room-types` |
| 4 | Select room type; load room numbers/names | `GET /libraries/{libraryId}/floors/{floorId}/rooms?roomTypeId=...` |
| 5 | Select room; load full seat chart | `GET /libraries/{libraryId}/rooms/{roomId}/seat-chart` |
| 6 | Tap seat; load booking details | `GET /libraries/{libraryId}/seats/{seatId}/details` |
| 7 | Select Full Day/Half Day; load matching plans | `GET /libraries/{libraryId}/membership-plans` |
| 8 | Continue to Payment; create pending admission and get payment summary | `POST /admissions` |
| 9 | Submit Cash or initiate Online Payment | `POST /admissions/{admissionId}/payments` |
| 10 | Confirm final status and show receipt | `GET /admissions/{admissionId}` |

All paths above are relative to `/api/v1`.

---

## 15. Important frontend/backend behavior

1. Remove the **Select New Floor** wording and show **Select Floor**.
2. Floor, room type and room lists must be dynamic from their respective GET APIs.
3. Changing floor resets room type, room, seat, seat details, selected slot and plan.
4. Changing room type resets room, seat, seat details, selected slot and plan.
5. Changing room refreshes the complete seat chart.
6. Seat chart must include booking/availability information for Full Day, Morning Half Day and Evening Half Day.
7. A partially occupied Half Day seat automatically selects Half Day and the remaining free session.
8. A fully occupied or pending seat cannot proceed to payment.
9. Only Full Day and Half Day are selectable in this flow. Do not show Single Day.
10. Membership plans must be filtered by the selected room type and selected time slot.
11. Changing the start date recalculates the end date using the selected plan duration.
12. Payment summary values must come from the selected plan / `POST /admissions` response, including total membership price, first installment, deposit, refundable flag, advance amount and remaining balance.
13. Cash and Online Payment must use separate server-side payment handling as described above.
14. Final admission status and receipt number must come from the backend.
15. All seat availability and payment validations must be repeated on the server to prevent stale UI data and duplicate allocation.

---

## 16. Backend acceptance checklist

- [ ] No Student Create API is included in this admission flow.
- [ ] No Student Search API is included in this admission flow.
- [ ] Existing `studentId` is accepted from the previous screen and validated.
- [ ] Floor GET returns all floors for the selected library.
- [ ] Room Type GET is filtered by `floorId`.
- [ ] Room GET is filtered by both `floorId` and `roomTypeId`.
- [ ] Seat chart GET returns all seats and their date/session availability.
- [ ] Seat detail GET returns booking details and available sessions.
- [ ] Half Day seat with one booked session exposes the other available session.
- [ ] Membership plan GET filters by room type and Full Day/Half Day.
- [ ] Single Day is not offered in this flow.
- [ ] Start/end dates follow one consistent plan-duration rule.
- [ ] Admission submission rechecks and holds the selected seat/session.
- [ ] Payment summary uses backend-calculated plan fees and first installment.
- [ ] Cash payment is recorded and returns a real receipt/status.
- [ ] Online payment is verified server-side before admission activation.
- [ ] Final admission GET returns the authoritative status and receipt.
- [ ] Duplicate seat allocation and duplicate payment requests are prevented.

**Minimum API set for the described flow:** APIs 1–9 above. The endpoints are proposed contracts and must be aligned with the actual backend route conventions before implementation.
