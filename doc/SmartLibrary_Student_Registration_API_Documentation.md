# SmartLibrary – Unified Student Creation & Self-Registration API Documentation

**Version:** 1.0  
**Date:** 30 November 2026  
**Scope:** Owner/Coordinator-created students and Student self-registration  
**Status:** Proposed API contract for Backend Developer

> **Important:** This document defines the API contract required by the agreed UI flows. The previously shared Swagger details confirm some existing Owner Student and OTP endpoints, but do not confirm all fields and password-reset behavior specified here. Endpoints or fields marked **PROPOSED** must be implemented or confirmed by the backend team. Do not treat this document as proof that these endpoints are already deployed.

---

## 1. Goal and two registration flows

Both flows must create the same core Student profile:

- Student Name
- Mobile Number
- Mobile OTP verification
- WhatsApp Number
- Email ID (optional)
- Gender
- Address

The Owner/Coordinator flow additionally supports optional Student ID Proof upload and sends the student a password-reset/setup link after the student record is created.

The Student self-registration flow additionally collects Password and Confirm Password. The backend stores the password securely; Confirm Password is a frontend-only confirmation field and must not be sent to the API.

### Flow A – Owner / Coordinator creates a student

1. Owner or Coordinator fills in the Student details.
2. Client requests an OTP for the student's mobile number.
3. Student's mobile OTP is verified.
4. Optional Student ID Proof is uploaded.
5. Client submits the Student creation request.
6. Backend creates the Student profile.
7. Backend initiates a password setup/reset link delivery to the student through a configured channel (WhatsApp, SMS, or Email).
8. UI shows a success message indicating that the link has been sent/requested.
9. Student opens the link, sets a password, and can log in using the mobile number and password.
10. Existing app flow continues to the New Admission screen after successful Student creation.

### Flow B – Student self-registers

1. Student fills in the same core Student details.
2. Student requests and verifies an OTP on the mobile number.
3. Student enters Password and Confirm Password.
4. Client submits the registration request with the verified OTP and password.
5. Backend creates the Student account and returns the agreed registration/session result.
6. On success, the app navigates to the Student Dashboard.

---

## 2. Common Student fields and validation

| Field | API key | Required | Validation / notes |
|---|---|---:|---|
| Student Name | `name` | Yes | Non-empty; trim leading/trailing spaces |
| Mobile Number | `mobile` | Yes | 10-digit Indian mobile number unless backend supports international format |
| WhatsApp Number | `whatsappNumber` | Yes | Valid phone number; may equal `mobile` |
| Same as Mobile | `whatsappSameAsMobile` | No | UI convenience flag; backend may store normalized WhatsApp number only |
| Email ID | `email` | No | Valid email format when supplied |
| Gender | `gender` | Yes | Suggested enum: `MALE`, `FEMALE`, `OTHER` |
| Address | `address` | Yes | Non-empty text |
| Student ID Proof | `studentIdProofUrl` | No | URL/file reference returned by upload API; Owner/Coordinator flow |
| OTP | `otp` | Where applicable | Six-digit code; never store or log plaintext OTP |
| Password | `password` | Student self-registration only | Enforce backend password policy |
| Confirm Password | Not sent | Frontend only | Must match `password` |

**Suggested request naming:** Use the exact keys above consistently across both flows. If the existing backend uses snake_case (for example `whatsapp_number`), backend and Flutter teams should agree on one convention before implementation.

---

## 3. Authentication and authorization

- Owner and Coordinator endpoints require `Authorization: Bearer <JWT>`.
- Backend must derive the acting user and permitted library scope from the authenticated token.
- Coordinator access must be limited to assigned library permissions.
- Student self-registration OTP request/verification and registration endpoints are public or use the backend's existing unauthenticated signup policy.
- Never trust a `role`, `ownerId`, `coordinatorId`, or `libraryId` supplied by the client to grant permissions.
- Student records must not be created across a library outside the authenticated Owner/Coordinator's permitted scope.
- Do not return passwords, password hashes, OTP values, or password-reset tokens in API responses.

---

# PART A – Owner / Coordinator creates a Student

## 4. Send Student Mobile OTP

**Existing Swagger endpoint previously supplied:**

`POST /api/v1/owner/students/mobile-verifications`

**Authentication:** Owner/Coordinator Bearer JWT  
**Content-Type:** `application/json`

### Request

```json
{
  "phone": "9876543210"
}
```

### Field details

| Field | Required | Description |
|---|---:|---|
| `phone` | Yes | Student mobile number to verify |

### Expected response – proposed normalized shape

```json
{
  "success": true,
  "message": "OTP sent successfully.",
  "data": {
    "verificationId": "verification_123",
    "phone": "9876543210",
    "expiresIn": 300,
    "resendAfter": 30
  }
}
```

The earlier Swagger summary confirms the endpoint and required `phone` field, but did not provide its exact response schema. `verificationId`, `expiresIn`, and `resendAfter` are therefore proposed response fields.

## 5. Verify Student Mobile OTP

**Existing Swagger endpoint previously supplied:**

`POST /api/v1/owner/students/mobile-verifications/verify`

**Authentication:** Owner/Coordinator Bearer JWT  
**Content-Type:** `application/json`

### Request

```json
{
  "phone": "9876543210",
  "otp": "123456"
}
```

### Expected response – proposed normalized shape

```json
{
  "success": true,
  "message": "Mobile number verified successfully.",
  "data": {
    "verificationId": "verification_123",
    "phone": "9876543210",
    "verified": true,
    "verificationToken": "short_lived_verification_token"
  }
}
```

### Verification rules

- OTP must be valid, unexpired, and associated with the submitted mobile number.
- A verification must not be reusable for a different mobile number.
- The backend should return a short-lived verification token or retain a server-side verification record.
- Student creation must reject an unverified mobile number.
- Development OTP such as `123456` must never be hardcoded as a production OTP.

**Alternative existing endpoint:**  
`POST /api/v1/owner/students/mobile-verifications/{verificationId}/verify` with body:

```json
{
  "otp": "123456"
}
```

Backend should choose and document one canonical verification method. Flutter should not need to guess between both.

## 6. Upload optional Student ID Proof

**Existing Swagger endpoint previously supplied:**

`POST /api/v1/owner/students/uploads`

**Authentication:** Owner/Coordinator Bearer JWT  
**Content-Type:** `multipart/form-data`

### Form fields

| Field | Required | Description |
|---|---:|---|
| `file` | Yes | Selected image/document binary |
| `kind` | No | Suggested value: `student_id_proof` |

### Expected response – proposed normalized shape

```json
{
  "success": true,
  "message": "File uploaded successfully.",
  "data": {
    "fileUrl": "https://files.example.com/student-id/abc123.jpg",
    "fileId": "file_abc123",
    "kind": "student_id_proof"
  }
}
```

The earlier Swagger summary confirms `file` and optional `kind`, but not the exact response fields or allowed `kind` values. Backend must confirm whether it returns a URL, file ID, or both.

If upload is skipped, Student creation must still be allowed.

## 7. Create Student – Owner / Coordinator

**Existing Swagger endpoint previously supplied:**

`POST /api/v1/owner/students`

**Authentication:** Owner/Coordinator Bearer JWT  
**Content-Type:** `application/json`

### Request

```json
{
  "name": "Rahim Ahmed",
  "phone": "9876543210",
  "whatsappNumber": "9876543210",
  "email": "rahim@example.com",
  "gender": "MALE",
  "address": "12 Park Street, Kolkata",
  "studentIdProofUrl": "https://files.example.com/student-id/abc123.jpg",
  "mobileVerificationId": "verification_123",
  "verificationToken": "short_lived_verification_token"
}
```

### Required fields

- `name`
- `phone`
- `whatsappNumber`
- `gender`
- `address`
- A valid mobile verification reference/token (exact mechanism to be finalized)

### Optional fields

- `email`
- `studentIdProofUrl`

`whatsappSameAsMobile` is optional and can be omitted if Flutter sends the resolved WhatsApp number in `whatsappNumber`.

### Expected success response – proposed

```json
{
  "success": true,
  "message": "Student created successfully. Password setup link has been sent.",
  "data": {
    "student": {
      "id": "student_123",
      "name": "Rahim Ahmed",
      "phone": "9876543210",
      "whatsappNumber": "9876543210",
      "email": "rahim@example.com",
      "gender": "MALE",
      "address": "12 Park Street, Kolkata",
      "studentIdProofUrl": "https://files.example.com/student-id/abc123.jpg",
      "status": "PENDING_PASSWORD_SETUP"
    },
    "passwordSetup": {
      "deliveryStatus": "REQUESTED",
      "deliveryChannel": "SMS"
    }
  }
}
```

### Important behavior

- Backend must create the Student only after verifying the mobile verification reference/token.
- Student creation and password setup-link initiation should be handled safely. If link delivery fails after Student creation, return a clear state that allows the Owner/Coordinator to retry sending the link without creating a duplicate Student.
- Do not return the reset/setup link token in the API response.
- The response should distinguish `CREATED` from `PASSWORD_LINK_SENT` or `PASSWORD_LINK_PENDING`.
- Student should be able to set a password through a secure, expiring, single-use link.
- The Student can then log in using the verified mobile number and newly set password.

## 8. Send / Resend Password Setup Link

**PROPOSED endpoint – not confirmed in the earlier Swagger summary:**

`POST /api/v1/owner/students/{studentId}/password-setup-link`

**Authentication:** Owner/Coordinator Bearer JWT

### Request

```json
{
  "preferredChannel": "AUTO"
}
```

Suggested `preferredChannel` values:

- `AUTO` – backend chooses an available configured channel
- `WHATSAPP`
- `SMS`
- `EMAIL`

### Response – proposed

```json
{
  "success": true,
  "message": "Password setup link delivery has been requested.",
  "data": {
    "studentId": "student_123",
    "deliveryStatus": "REQUESTED",
    "deliveryChannel": "WHATSAPP"
  }
}
```

The backend must confirm which delivery channels are configured and available. The UI should not promise that WhatsApp, SMS, or Email delivery succeeded unless the provider confirms it.

## 9. Student sets password using the link

**PROPOSED public endpoint – not confirmed in the earlier Swagger summary:**

`POST /api/v1/auth/password/setup`

### Request

```json
{
  "token": "single_use_password_setup_token",
  "password": "Student@123",
  "confirmPassword": "Student@123"
}
```

### Response – proposed

```json
{
  "success": true,
  "message": "Password set successfully. You can now log in."
}
```

### Security rules

- Token must be random, securely generated, short-lived, and single-use.
- Store only a secure hash of the token.
- Reject expired, invalid, or already-used tokens.
- Validate password policy on the backend.
- Do not automatically expose the password or token to Owner/Coordinator.

---

# PART B – Student self-registration

## 10. Send Student Registration OTP

**Existing auth endpoint previously referenced:**

`POST /api/v1/auth/send-otp`

**Authentication:** Public signup flow, subject to backend rate limits  
**Content-Type:** `application/json`

### Request

```json
{
  "phone": "9876543210"
}
```

### Expected response – proposed normalized shape

```json
{
  "success": true,
  "message": "OTP sent successfully.",
  "data": {
    "verificationId": "student_verification_456",
    "phone": "9876543210",
    "expiresIn": 300,
    "resendAfter": 30
  }
}
```

The earlier project discussion referenced `/api/v1/auth/send-otp` and `/api/v1/auth/resend-otp`, but did not provide their exact response schemas.

## 11. Verify Student Registration OTP

**PROPOSED endpoint if the current backend does not expose a separate verification endpoint:**

`POST /api/v1/auth/verify-otp`

### Request

```json
{
  "phone": "9876543210",
  "otp": "123456"
}
```

### Response – proposed

```json
{
  "success": true,
  "message": "Mobile number verified successfully.",
  "data": {
    "verificationId": "student_verification_456",
    "phone": "9876543210",
    "verified": true,
    "verificationToken": "short_lived_verification_token"
  }
}
```

If the backend instead verifies OTP during the final registration request, it must document that behavior and the Flutter flow should use that single agreed method.

## 12. Register Student

**Existing endpoint previously referenced:**

`POST /api/v1/students/register`

**Authentication:** Public signup flow, subject to backend signup policy  
**Content-Type:** `application/json`

### Request

```json
{
  "name": "Rahim Ahmed",
  "mobile": "9876543210",
  "whatsappNumber": "9876543210",
  "email": "rahim@example.com",
  "gender": "MALE",
  "address": "12 Park Street, Kolkata",
  "password": "Student@123",
  "otp": "123456",
  "verificationId": "student_verification_456",
  "verificationToken": "short_lived_verification_token"
}
```

### Required fields

- `name`
- `mobile`
- `whatsappNumber`
- `gender`
- `address`
- `password`
- Valid OTP verification proof (`otp` or verification token, as agreed)

### Optional fields

- `email`

### Confirm Password

`confirmPassword` must be checked in Flutter and must match `password`, but it should not be sent to the backend. If backend policy requires it, backend should explicitly document that exception.

### Expected success response – proposed

```json
{
  "success": true,
  "message": "Student registration successful.",
  "data": {
    "student": {
      "id": "student_456",
      "name": "Rahim Ahmed",
      "mobile": "9876543210",
      "whatsappNumber": "9876543210",
      "email": "rahim@example.com",
      "gender": "MALE",
      "address": "12 Park Street, Kolkata",
      "status": "ACTIVE"
    },
    "tokens": {
      "accessToken": "access_token_value",
      "refreshToken": "refresh_token_value"
    }
  }
}
```

### Registration behavior

- Verify the mobile OTP before creating the account.
- Enforce unique mobile number.
- Hash the password using a secure password-hashing algorithm.
- Create the Student profile and authentication account consistently.
- Prefer returning the authenticated session after successful registration so the app can navigate directly to Student Dashboard.
- If the backend does not return tokens, document the required login step and its request schema. Do not make Flutter guess.

## 13. Resend Student Registration OTP

**Existing endpoint previously referenced:**

`POST /api/v1/auth/resend-otp`

### Request

```json
{
  "phone": "9876543210"
}
```

### Response – proposed

```json
{
  "success": true,
  "message": "OTP resent successfully.",
  "data": {
    "expiresIn": 300,
    "resendAfter": 30
  }
}
```

Apply rate limiting and resend cooldown on the backend.

---

# PART C – Shared API behavior and error handling

## 14. Suggested HTTP status codes

| Status | Meaning |
|---:|---|
| `200` | Request successful |
| `201` | Student created / registered |
| `400` | Invalid request or validation failure |
| `401` | Missing or invalid authentication |
| `403` | User lacks permission for the requested library/student |
| `404` | Student, verification, or token not found |
| `409` | Mobile number already registered / duplicate conflict |
| `410` | OTP or password setup token expired |
| `422` | OTP invalid or business validation failed |
| `429` | OTP request/resend rate limit exceeded |
| `500` | Unexpected server error |

## 15. Standard error response – suggested

```json
{
  "success": false,
  "message": "Validation failed.",
  "errors": {
    "mobile": "This mobile number is already registered."
  }
}
```

Flutter should display field-level errors where possible and a general error message for unexpected failures.

## 16. Security and data rules

1. Never log OTPs, passwords, password-reset tokens, or verification tokens.
2. OTP must expire and have a limited number of attempts.
3. Apply OTP send/resend rate limits.
4. Bind OTP verification to the exact mobile number and registration flow.
5. Prevent duplicate Student creation for the same mobile number.
6. Use HTTPS for all authentication and registration requests.
7. Passwords must be hashed on the backend; never store plaintext passwords.
8. Password setup tokens must be single-use and expire.
9. Owner/Coordinator must only create Students within their authorized library scope.
10. Student self-registration must follow the backend's agreed library assignment/onboarding policy. This document does not assume how a self-registered Student is assigned to a library.
11. Use a request idempotency mechanism for Student creation if the backend supports it, so retrying after a network timeout does not create duplicate Students.

---

# PART D – Flutter UI mapping

## 17. Owner / Coordinator UI mapping

| UI element | API action |
|---|---|
| Student Name | Sent in Student Create request |
| Mobile Number | Used for OTP and Student Create |
| Verify Mobile Number | Send OTP endpoint |
| OTP input / Verify | Verify OTP endpoint |
| WhatsApp Number | Sent in Student Create request |
| Same as Mobile checkbox | Flutter copies mobile into WhatsApp field |
| Email ID | Optional Student Create field |
| Gender | Student Create field |
| Address | Student Create field |
| Student ID Proof | Optional upload endpoint; returned reference sent in Student Create |
| Submit Student | Owner Student Create endpoint |
| Success Snackbar | Show backend-confirmed creation/link-delivery status |
| New Admission navigation | Continue only after Student creation succeeds |

## 18. Student self-registration UI mapping

| UI element | API action |
|---|---|
| Student Name | Registration request |
| Mobile Number | Send OTP and registration |
| Verify Mobile Number | Send OTP endpoint |
| OTP input / Verify | Verify OTP endpoint or final registration verification |
| WhatsApp Number | Registration request |
| Same as Mobile checkbox | Flutter copies mobile into WhatsApp field |
| Email ID | Optional registration field |
| Gender | Registration field |
| Address | Registration field |
| Password | Registration request |
| Confirm Password | Frontend validation only |
| Register | Student Registration endpoint |
| Success | Save returned session and navigate to Student Dashboard |

---

# PART E – Backend decisions required before implementation

The following points are not fully specified by the previously supplied Swagger information and must be confirmed by the backend developer:

1. Does Owner Student Create require a `verificationId`, a `verificationToken`, or only a verified phone record?
2. What is the exact response schema of the Owner OTP send and verify endpoints?
3. Does the upload endpoint return a URL, file ID, or both?
4. What exact `kind` value should be used for Student ID Proof?
5. Will `POST /api/v1/owner/students` accept `whatsappNumber`, `gender`, and `address`?
6. Which service sends the password setup link: WhatsApp, SMS, Email, or automatic fallback?
7. What endpoint will create/resend the password setup link?
8. What endpoint will accept the password setup token and new password?
9. Does `/api/v1/auth/send-otp` support the Student registration flow, and is there a separate OTP verification endpoint?
10. Will `/api/v1/students/register` accept WhatsApp, Gender, and Address?
11. Will Student registration return access and refresh tokens directly?
12. How will a self-registered Student be associated with a Library, since no library selection/assignment rule was specified here?
13. Are mobile numbers unique globally or unique within a Library?
14. What password policy, OTP expiry, retry limit, and rate limits should apply?

---

## 19. Acceptance checklist

### Owner / Coordinator
- [ ] Owner can request OTP for a Student mobile number.
- [ ] Coordinator can request OTP within assigned permissions.
- [ ] OTP verification is required before Student creation.
- [ ] Name, Mobile, WhatsApp, Gender, and Address are required.
- [ ] Email and Student ID Proof are optional.
- [ ] Student ID Proof can be uploaded and its returned reference saved.
- [ ] Student is created only once.
- [ ] Password setup link delivery status is reported accurately.
- [ ] Student can set a password through a secure link.
- [ ] Successful creation continues to the existing New Admission screen.

### Student self-registration
- [ ] Student enters the same common profile fields.
- [ ] Mobile OTP verification is required.
- [ ] Password and Confirm Password are required in the UI.
- [ ] Password and Confirm Password must match.
- [ ] Confirm Password is not sent to the API.
- [ ] Student registration creates the account only once.
- [ ] Successful registration returns a session or documents the required login step.
- [ ] Student reaches the Student Dashboard after successful authentication.

### Overall
- [ ] Both flows use consistent Student profile field names and validation rules.
- [ ] Backend enforces validation and security independently of Flutter.
- [ ] No API response exposes OTP, password, or password-reset token.
- [ ] Error and retry behavior is documented.
- [ ] Existing API contracts are updated in Swagger.

**End of document.**
