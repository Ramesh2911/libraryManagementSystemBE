# SmartLibrary — Owner Dashboard API Specification

This document details the complete backend API specification for the **Owner Dashboard** in the **SmartLibrary** platform. It provides the contract for multi-hub switching, real-time seat occupancy metrics, business financial overviews, periodic revenue analytics with sparkline graph data, quick administrative actions, promotional banners, and notification indicators.

---

## 1. Architecture & Global Standards

### 1.1 Base Configuration
- **Base URL**: `https://api.smartlibrary.app/v1`
- **Protocol**: HTTPS / RESTful JSON
- **Authentication**: Bearer Token (JWT) in HTTP `Authorization` Header.
- **Hub Context Scoping**:
  - The client transmits the active hub identifier via the custom HTTP header:
    ```http
    X-Hub-Id: hub_8829a1b4
    ```
  - Alternatively, endpoints accept the `?hubId=hub_8829a1b4` query parameter. If neither is provided, the backend falls back to the owner's primary or last active hub.

### 1.2 Headers
```http
Authorization: Bearer <JWT_ACCESS_TOKEN>
X-Hub-Id: <ACTIVE_HUB_ID>
Content-Type: application/json
Accept: application/json
```

### 1.3 Unified API Envelope

#### Success Envelope (HTTP 200 / 201)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Dashboard data retrieved successfully",
  "data": {},
  "timestamp": "2026-11-24T11:15:00Z"
}
```

#### Error Envelope (HTTP 4xx / 5xx)
```json
{
  "success": false,
  "statusCode": 400,
  "error": "HUB_NOT_FOUND",
  "message": "The specified study hub does not exist or does not belong to this owner.",
  "errors": [],
  "timestamp": "2026-11-24T11:15:00Z"
}
```

---

## 2. Hub Management & Hub Switcher Feature

Owners can operate multiple reading rooms / study hubs under a single account. The dashboard header allows switching between hubs on the fly, immediately updating all metrics, seats, revenue, and quick actions.

```mermaid
sequenceDiagram
    autonumber
    actor Owner as Owner (App / Web)
    participant Client as Flutter Dashboard
    participant API as SmartLibrary API
    participant DB as Database

    Owner->>Client: Tap Hub Selector in Dashboard Header
    Client->>API: GET /owner/hubs
    API->>DB: Query hubs where owner_id = :userId
    DB-->>API: Return list of active hubs
    API-->>Client: 200 OK [Hubs list with active marker]
    Client-->>Owner: Display "Change Hub" Modal Bottom Sheet
    Owner->>Client: Select "Study Point" (hub_3391b2c5)
    Client->>API: PUT /owner/hubs/switch { "hubId": "hub_3391b2c5" }
    API->>DB: Update owner.last_active_hub_id
    DB-->>API: Persisted
    API-->>Client: 200 OK { activeHub, sessionContext }
    Client->>API: GET /owner/dashboard (X-Hub-Id: hub_3391b2c5)
    API-->>Client: 200 OK [Refreshed Dashboard Data]
    Client-->>Owner: UI Updates to Study Point metrics
```

---

### 2.1 List All Owner Hubs

Retrieves all reading rooms / study hubs owned by the authenticated owner to populate the "Change Hub" bottom sheet.

- **Endpoint**: `GET /api/v1/owner/hubs`
- **Authentication**: Required (`owner` role)

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Owner hubs retrieved successfully",
  "data": {
    "activeHubId": "hub_8829a1b4",
    "totalHubs": 3,
    "hubs": [
      {
        "id": "hub_8829a1b4",
        "name": "Smart Study Hub",
        "code": "SSH-PUN-01",
        "isActive": true,
        "isPrimary": true,
        "address": {
          "line1": "104, Business Guild, Opp. City Mall",
          "area": "Bhavani Peth",
          "city": "Pune",
          "state": "Maharashtra",
          "pincode": "411042"
        },
        "stats": {
          "totalSeats": 60,
          "occupiedSeats": 42,
          "occupancyRate": 70.0,
          "coordinatorsCount": 2,
          "activeStudents": 288
        },
        "createdAt": "2025-01-15T09:30:00Z"
      },
      {
        "id": "hub_3391b2c5",
        "name": "Study Point",
        "code": "STP-PUN-02",
        "isActive": false,
        "isPrimary": false,
        "address": {
          "line1": "2nd Floor, Sai Complex",
          "area": "FC Road, Shivajinagar",
          "city": "Pune",
          "state": "Maharashtra",
          "pincode": "411005"
        },
        "stats": {
          "totalSeats": 85,
          "occupiedSeats": 64,
          "occupancyRate": 75.3,
          "coordinatorsCount": 3,
          "activeStudents": 340
        },
        "createdAt": "2025-06-20T11:00:00Z"
      },
      {
        "id": "hub_7718c9f0",
        "name": "Knowledge Hub",
        "code": "KNH-PUN-03",
        "isActive": false,
        "isPrimary": false,
        "address": {
          "line1": "Near Karve Statue",
          "area": "Kothrud",
          "city": "Pune",
          "state": "Maharashtra",
          "pincode": "411038"
        },
        "stats": {
          "totalSeats": 50,
          "occupiedSeats": 35,
          "occupancyRate": 70.0,
          "coordinatorsCount": 1,
          "activeStudents": 180
        },
        "createdAt": "2025-10-10T14:20:00Z"
      }
    ]
  },
  "timestamp": "2026-11-24T11:15:00Z"
}
```

---

### 2.2 Switch Active Hub Context

Switches the active managing hub context on the server session and client cache.

- **Endpoint**: `PUT /api/v1/owner/hubs/switch`
- **Authentication**: Required (`owner` role)

#### Request Body
```json
{
  "hubId": "hub_3391b2c5"
}
```

#### Field Validation
| Field | Type | Mandatory | Description |
| :--- | :--- | :--- | :--- |
| `hubId` | String | Yes | ID of the target hub. Must be owned by the authenticated owner. |

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Active hub context switched successfully",
  "data": {
    "activeHub": {
      "id": "hub_3391b2c5",
      "name": "Study Point",
      "code": "STP-PUN-02",
      "location": "FC Road, Shivajinagar, Pune",
      "totalFloors": 2,
      "availableZones": ["AC Zone", "Non AC Zone"]
    },
    "switchedAt": "2026-11-24T11:15:30Z"
  },
  "timestamp": "2026-11-24T11:15:30Z"
}
```

---

## 3. Comprehensive Owner Dashboard Endpoint

Aggregates all top-level widgets, counters, seat metrics, business analytics, promotional offers, and quick actions in a single optimized payload.

- **Endpoint**: `GET /api/v1/owner/dashboard`
- **Method**: `GET`
- **Authentication**: Required (`owner` role)
- **Headers**:
  ```http
  Authorization: Bearer <TOKEN>
  X-Hub-Id: hub_8829a1b4
  ```
- **Query Parameters**:
  | Parameter | Type | Required | Default | Description |
  | :--- | :--- | :--- | :--- | :--- |
  | `hubId` | String | No | Active Hub | Hub identifier to scope metrics. |
  | `revenuePeriod` | String | No | `This Month` | Period for revenue calculation: `Today`, `This Week`, `This Month`, `Last Month`, `This Year`. |
  | `floorId` | String | No | `All Floors` | Filter for seat metrics (`floor_1`, `floor_2`, `all`). |
  | `zoneId` | String | No | `All` | Filter for seat metrics (`ac`, `non_ac`, `all`). |

---

### 3.1 Complete Dashboard Response Payload (200 OK)

```json
{
  "success": true,
  "statusCode": 200,
  "message": "Owner dashboard loaded successfully",
  "data": {
    "header": {
      "user": {
        "id": "usr_owner_0921",
        "fullName": "Vaibhav",
        "role": "owner",
        "avatarUrl": "https://cdn.smartlibrary.app/avatars/usr_owner_0921.jpg",
        "hasUnreadNotifications": true,
        "unreadNotificationsCount": 3
      },
      "activeHub": {
        "id": "hub_8829a1b4",
        "name": "Smart Study Hub",
        "code": "SSH-PUN-01",
        "location": "Bhavani Peth, Pune",
        "city": "Pune",
        "hasMultipleHubs": true,
        "totalHubsCount": 3
      }
    },
    "seatOverview": {
      "filterOptions": {
        "floors": [
          { "id": "all", "label": "All Floors", "isSelected": false },
          { "id": "floor_1", "label": "Floor 1", "isSelected": true },
          { "id": "floor_2", "label": "Floor 2", "isSelected": false }
        ],
        "zones": [
          { "id": "all", "label": "All", "isSelected": false },
          { "id": "ac_zone", "label": "AC Zone", "isSelected": true },
          { "id": "non_ac_zone", "label": "Non AC Zone", "isSelected": false }
        ]
      },
      "selectedFloor": {
        "id": "floor_1",
        "label": "Floor 1"
      },
      "selectedZone": {
        "id": "ac_zone",
        "label": "AC Zone"
      },
      "metrics": {
        "totalSeats": {
          "title": "Total Seats",
          "count": 60,
          "percentage": "100%",
          "colorHex": "#111827"
        },
        "filledSeats": {
          "title": "Filled Seats",
          "count": 42,
          "percentage": "70%",
          "colorHex": "#EF4444"
        },
        "vacantSeats": {
          "title": "Vacant Seats",
          "count": 14,
          "percentage": "23%",
          "colorHex": "#10B981"
        },
        "pendingSeats": {
          "title": "Pending Seats",
          "count": 4,
          "percentage": "7%",
          "colorHex": "#F59E0B"
        }
      }
    },
    "bannerOffer": {
      "id": "promo_ann_2026",
      "isVisible": true,
      "tag": "LIMITED TIME OFFER",
      "discountLabel": "69% OFF",
      "title": "Annual Plan at",
      "currencySymbol": "₹",
      "discountedPrice": 749,
      "originalPrice": 2399,
      "billingCycle": "yearly",
      "actionRoute": "/owner/subscription-plans",
      "expiresAt": "2026-12-31T23:59:59Z"
    },
    "businessOverview": {
      "sectionTitle": "Business Overview",
      "stats": [
        {
          "id": "stat_delay_overdue",
          "title": "Delay / Overdue",
          "value": "28",
          "numericValue": 28,
          "subtitle": "View Details ›",
          "colorHex": "#FF8500",
          "iconKey": "schedule_rounded",
          "targetRoute": "/owner/fee-reminders",
          "trend": {
            "direction": "up",
            "percentage": 5.2,
            "periodComparison": "vs last month"
          }
        },
        {
          "id": "stat_total_students",
          "title": "Total Students",
          "value": "288",
          "numericValue": 288,
          "subtitle": "View Details ›",
          "colorHex": "#7442F4",
          "iconKey": "groups_rounded",
          "targetRoute": "/owner/students",
          "trend": {
            "direction": "up",
            "percentage": 12.8,
            "periodComparison": "vs last month"
          }
        },
        {
          "id": "stat_overdue_amount",
          "title": "Overdue Amount",
          "value": "₹ 12,850",
          "numericValue": 12850,
          "subtitle": "View Details ›",
          "colorHex": "#E51B23",
          "iconKey": "currency_rupee_rounded",
          "targetRoute": "/owner/advance-dues",
          "trend": {
            "direction": "down",
            "percentage": 3.1,
            "periodComparison": "vs last month"
          }
        },
        {
          "id": "stat_today_collection",
          "title": "Today's Collection",
          "value": "₹ 12,850",
          "numericValue": 12850,
          "subtitle": "View Details ›",
          "colorHex": "#149B63",
          "iconKey": "currency_rupee_rounded",
          "targetRoute": "/owner/transactions",
          "trend": {
            "direction": "up",
            "percentage": 18.4,
            "periodComparison": "vs yesterday"
          }
        },
        {
          "id": "stat_monthly_revenue",
          "title": "Monthly Revenue",
          "value": "₹ 1,12,850",
          "numericValue": 112850,
          "subtitle": "View Details ›",
          "colorHex": "#F27B85",
          "iconKey": "account_balance_wallet_rounded",
          "targetRoute": "/owner/analytics",
          "trend": {
            "direction": "up",
            "percentage": 14.2,
            "periodComparison": "vs last month"
          }
        },
        {
          "id": "stat_visit_today",
          "title": "Visit Today",
          "value": "28",
          "numericValue": 28,
          "subtitle": "View Details ›",
          "colorHex": "#2589D5",
          "iconKey": "visibility_rounded",
          "targetRoute": "/add-visitor",
          "trend": {
            "direction": "up",
            "percentage": 8.0,
            "periodComparison": "vs yesterday"
          }
        }
      ]
    },
    "revenueOverview": {
      "sectionTitle": "Revenue Overview",
      "selectedPeriod": "This Month",
      "periodOptions": ["Today", "This Week", "This Month", "Last Month", "This Year"],
      "cardTitle": "This Month Revenue",
      "growthRate": "+14.2%",
      "isGrowthPositive": true,
      "totalRevenue": "₹ 68,450",
      "totalRevenueRaw": 68450,
      "currency": "INR",
      "detailsRoute": "/owner-analytics",
      "chart": {
        "xMin": 0,
        "xMax": 7,
        "yMin": 0,
        "yMax": 85000,
        "highlightedPointIndex": 6,
        "highlightedLabel": "₹ 68,450",
        "points": [
          { "index": 0, "label": "Week 1", "date": "2026-11-01", "amount": 18200, "normalizedX": 0.00, "normalizedY": 0.82 },
          { "index": 1, "label": "Week 1 Mid", "date": "2026-11-05", "amount": 34100, "normalizedX": 0.13, "normalizedY": 0.48 },
          { "index": 2, "label": "Week 2", "date": "2026-11-09", "amount": 31200, "normalizedX": 0.25, "normalizedY": 0.53 },
          { "index": 3, "label": "Week 2 Mid", "date": "2026-11-13", "amount": 51000, "normalizedX": 0.39, "normalizedY": 0.25 },
          { "index": 4, "label": "Week 3", "date": "2026-11-17", "amount": 42500, "normalizedX": 0.52, "normalizedY": 0.35 },
          { "index": 5, "label": "Week 3 Mid", "date": "2026-11-20", "amount": 62000, "normalizedX": 0.66, "normalizedY": 0.12 },
          { "index": 6, "label": "Week 4", "date": "2026-11-23", "amount": 68450, "normalizedX": 0.82, "normalizedY": 0.30 },
          { "index": 7, "label": "Month End (Est.)", "date": "2026-11-30", "amount": 75000, "normalizedX": 1.00, "normalizedY": 0.05 }
        ]
      }
    },
    "quickActions": [
      {
        "id": "qa_add_student",
        "label": "Add Students",
        "iconKey": "school_rounded",
        "backgroundColorHex": "#E4F0FF",
        "iconColorHex": "#2589D5",
        "targetRoute": "/owner-add-student",
        "badgeCount": null
      },
      {
        "id": "qa_fee_collection",
        "label": "Fee Collection",
        "iconKey": "currency_rupee_rounded",
        "backgroundColorHex": "#D1FFDF",
        "iconColorHex": "#18B86D",
        "targetRoute": "/owner-fee-collection",
        "badgeCount": null
      },
      {
        "id": "qa_overdue_list",
        "label": "Overdue List",
        "iconKey": "error_rounded",
        "backgroundColorHex": "#FFDAD7",
        "iconColorHex": "#E85120",
        "targetRoute": "/owner/fee-reminders",
        "badgeCount": 28
      },
      {
        "id": "qa_expenses",
        "label": "Expenses",
        "iconKey": "account_balance_wallet_rounded",
        "backgroundColorHex": "#E0D5FF",
        "iconColorHex": "#4338D8",
        "targetRoute": "/owner/expenses",
        "badgeCount": null
      },
      {
        "id": "qa_coordinators",
        "label": "Coordinators",
        "iconKey": "person_rounded",
        "backgroundColorHex": "#FFE9CA",
        "iconColorHex": "#D56D16",
        "targetRoute": "/manage-coordinators",
        "badgeCount": 3
      }
    ],
    "floatingAction": {
      "label": "Add Reading Room",
      "iconKey": "meeting_room_rounded",
      "targetRoute": "/basic-details"
    }
  },
  "timestamp": "2026-11-24T11:15:00Z"
}
```

---

## 4. Modular Sub-Resource Endpoints

In addition to the composite endpoint above, individual sub-resource endpoints allow the mobile and web clients to perform targeted background refreshes or filter updates without re-fetching the entire dashboard.

### 4.1 Filter Seat Overview by Floor & Zone

Invoked when the owner toggles the floor dropdown ("Floor 1", "Floor 2", "All Floors") or zone dropdown ("AC Zone", "Non AC Zone", "All") in `SeatOverviewCard`.

- **Endpoint**: `GET /api/v1/owner/dashboard/seats`
- **Authentication**: Required (`owner` role)
- **Query Parameters**:
  - `hubId` (String, required): Hub ID.
  - `floor` (String, optional, default: `all`): Floor identifier (`floor_1`, `floor_2`, `all`).
  - `zone` (String, optional, default: `all`): Zone identifier (`ac_zone`, `non_ac_zone`, `all`).

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Seat metrics calculated",
  "data": {
    "hubId": "hub_8829a1b4",
    "floor": "Floor 1",
    "zone": "AC Zone",
    "summary": {
      "totalSeats": 60,
      "filledSeats": 42,
      "vacantSeats": 14,
      "pendingSeats": 4
    },
    "percentages": {
      "filledPercentage": 70.0,
      "vacantPercentage": 23.3,
      "pendingPercentage": 6.7
    },
    "seatMapSummary": {
      "rows": 6,
      "columns": 10,
      "activeAllocations": 42
    }
  },
  "timestamp": "2026-11-24T11:16:00Z"
}
```

---

### 4.2 Revenue Analytics by Period

Invoked when the user toggles the revenue timeframe dropdown in `RevenueOverview` (e.g. `This Month`, `This Week`, `This Year`).

- **Endpoint**: `GET /api/v1/owner/dashboard/revenue`
- **Authentication**: Required (`owner` role)
- **Query Parameters**:
  - `hubId` (String, required): Hub ID.
  - `period` (String, required): `Today` | `This Week` | `This Month` | `Last Month` | `This Year`.

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Revenue period metrics loaded",
  "data": {
    "period": "This Month",
    "currency": "INR",
    "currencySymbol": "₹",
    "totalRevenue": 68450.00,
    "formattedTotal": "₹ 68,450",
    "growth": {
      "rate": 14.2,
      "formatted": "+14.2%",
      "isPositive": true,
      "previousPeriodTotal": 59920.00
    },
    "breakdownByMethod": {
      "upi": 48200.00,
      "cash": 14250.00,
      "card": 4000.00,
      "netBanking": 2000.00
    },
    "sparkline": {
      "min": 18200,
      "max": 75000,
      "points": [
        { "x": 0.00, "y": 0.82, "amount": 18200, "label": "01 Nov" },
        { "x": 0.13, "y": 0.48, "amount": 34100, "label": "05 Nov" },
        { "x": 0.25, "y": 0.53, "amount": 31200, "label": "09 Nov" },
        { "x": 0.39, "y": 0.25, "amount": 51000, "label": "13 Nov" },
        { "x": 0.52, "y": 0.35, "amount": 42500, "label": "17 Nov" },
        { "x": 0.66, "y": 0.12, "amount": 62000, "label": "20 Nov" },
        { "x": 0.82, "y": 0.30, "amount": 68450, "label": "23 Nov", "isHighlight": true },
        { "x": 1.00, "y": 0.05, "amount": 75000, "label": "30 Nov" }
      ]
    }
  },
  "timestamp": "2026-11-24T11:16:15Z"
}
```

---

### 4.3 Dismiss or Interact with Promotional Offer

Triggered when the owner taps or dismisses the animated `AnnualOfferCard` on the dashboard.

- **Endpoint**: `POST /api/v1/owner/dashboard/offers/{offerId}/action`
- **Authentication**: Required (`owner` role)

#### Request Body
```json
{
  "action": "dismiss",
  "clientTimestamp": "2026-11-24T11:16:30Z"
}
```
*`action` accepts: `viewed` | `clicked` | `dismiss`*

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Offer action recorded",
  "data": {
    "offerId": "promo_ann_2026",
    "status": "dismissed",
    "willShowAgainAfter": "2026-12-01T00:00:00Z"
  },
  "timestamp": "2026-11-24T11:16:30Z"
}
```

---

### 4.4 Real-time Notification Status & Counter

Triggered by the notification bell icon in the dashboard header.

- **Endpoint**: `GET /api/v1/owner/notifications/unread-count`
- **Authentication**: Required (`owner` role)

#### Response (200 OK)
```json
{
  "success": true,
  "statusCode": 200,
  "message": "Unread notification count retrieved",
  "data": {
    "unreadCount": 3,
    "hasUrgentAlerts": true,
    "latestAlerts": [
      {
        "id": "notif_01",
        "title": "Overdue Fee Alert",
        "message": "5 student renewals are overdue today at Smart Study Hub.",
        "category": "FEE_REMINDER",
        "createdAt": "2026-11-24T10:00:00Z"
      }
    ]
  },
  "timestamp": "2026-11-24T11:16:45Z"
}
```

- **Mark Notifications as Read**: `PATCH /api/v1/owner/notifications/mark-read`
  ```json
  {
    "markAll": true
  }
  ```

---

## 5. Domain Models & Field Definition Matrix

This comprehensive dictionary defines every data field returned in the Owner Dashboard API responses:

| Component Section | Field Name | Data Type | Nullable | Description & UI Target |
| :--- | :--- | :--- | :---: | :--- |
| **Header** | `user.id` | String | No | Unique owner ID (`usr_owner_0921`). |
| **Header** | `user.fullName` | String | No | Name displayed in `Hello, {userName}!`. |
| **Header** | `user.avatarUrl` | String | Yes | Profile picture URL. Renders gradient circle fallback if null. |
| **Header** | `user.hasUnreadNotifications` | Boolean | No | Displays red badge dot on bell icon if `true`. |
| **Header (Hub)** | `activeHub.id` | String | No | Active reading room ID. Scopes all subsequent queries. |
| **Header (Hub)** | `activeHub.name` | String | No | Name displayed beside book icon (`Smart Study Hub`). |
| **Header (Hub)** | `activeHub.location` | String | No | Sub-location/City subtitle (`Bhavani Peth, Pune`). |
| **Header (Hub)** | `activeHub.hasMultipleHubs` | Boolean | No | Enables down chevron dropdown arrow if `true`. |
| **Seats** | `seatOverview.selectedFloor` | Object | No | Active floor filter object (`Floor 1`). |
| **Seats** | `seatOverview.selectedZone` | Object | No | Active zone filter object (`AC Zone`). |
| **Seats** | `metrics.totalSeats.count` | Integer | No | Total physical seats capacity (e.g. `60`). |
| **Seats** | `metrics.filledSeats.count` | Integer | No | Occupied/allotted seats (e.g. `42`). |
| **Seats** | `metrics.filledSeats.percentage` | String | No | Calculated occupancy percentage string (`70%`). |
| **Seats** | `metrics.vacantSeats.count` | Integer | No | Available seats ready for admission (e.g. `14`). |
| **Seats** | `metrics.pendingSeats.count` | Integer | No | Bookings requested/unconfirmed (e.g. `4`). |
| **Offer Banner** | `bannerOffer.tag` | String | No | Badge tag (`LIMITED TIME OFFER`). |
| **Offer Banner** | `bannerOffer.discountLabel` | String | No | Pulsing discount badge (`69% OFF`). |
| **Offer Banner** | `bannerOffer.discountedPrice` | Integer | No | Offer price count-up animation target (`₹749`). |
| **Offer Banner** | `bannerOffer.originalPrice` | Integer | No | Strikethrough price display (`₹2,399`). |
| **Overview Card 1**| `stat_delay_overdue.value` | String | No | Count of overdue accounts (`28`). |
| **Overview Card 2**| `stat_total_students.value` | String | No | Total active student enrollments (`288`). |
| **Overview Card 3**| `stat_overdue_amount.value` | String | No | Currency sum of overdue fees (`₹ 12,850`). |
| **Overview Card 4**| `stat_today_collection.value`| String | No | Fees collected today (`₹ 12,850`). |
| **Overview Card 5**| `stat_monthly_revenue.value` | String | No | Total MTD collection (`₹ 1,12,850`). |
| **Overview Card 6**| `stat_visit_today.value` | String | No | Total student/parent visitors logged today (`28`). |
| **Revenue** | `revenueOverview.cardTitle` | String | No | Label above revenue amount (`This Month Revenue`). |
| **Revenue** | `revenueOverview.growthRate` | String | No | Calculated growth text (`+14.2%`). |
| **Revenue** | `revenueOverview.totalRevenue`| String | No | Main revenue display (`₹ 68,450`). |
| **Revenue Chart** | `chart.points` | Array | No | 8 coordinate points for `RevenueChartPainter` bezier curve. |
| **Revenue Chart** | `chart.points[].normalizedX`| Float | No | X ratio ($0.0$ to $1.0$) for canvas coordinate calculation. |
| **Revenue Chart** | `chart.points[].normalizedY`| Float | No | Y ratio ($0.0$ to $1.0$) inverted for canvas height. |
| **Quick Action 1** | `qa_add_student` | Object | No | Route: `/owner-add-student`, Color: `#E4F0FF`, `#2589D5`. |
| **Quick Action 2** | `qa_fee_collection` | Object | No | Route: `/owner-fee-collection`, Color: `#D1FFDF`, `#18B86D`. |
| **Quick Action 3** | `qa_overdue_list` | Object | No | Route: `/owner/fee-reminders`, Color: `#FFDAD7`, `#E85120`. |
| **Quick Action 4** | `qa_expenses` | Object | No | Route: `/owner/expenses`, Color: `#E0D5FF`, `#4338D8`. |
| **Quick Action 5** | `qa_coordinators` | Object | No | Route: `/manage-coordinators`, Color: `#FFE9CA`, `#D56D16`. |
| **Floating Action**| `floatingAction.label` | String | No | Primary action button (`Add Reading Room`). |

---

## 6. Client-Side Provider Integration (Flutter)

The following Dart snippet illustrates how `DashboardProvider` consumes this API contract using `http` / `dio`:

```dart
class DashboardApiService {
  final Dio _dio;

  DashboardApiService(this._dio);

  Future<DashboardResponse> fetchDashboard({
    required String hubId,
    String revenuePeriod = 'This Month',
    String? floor,
    String? zone,
  }) async {
    final response = await _dio.get(
      '/owner/dashboard',
      queryParameters: {
        'hubId': hubId,
        'revenuePeriod': revenuePeriod,
        if (floor != null) 'floorId': floor,
        if (zone != null) 'zoneId': zone,
      },
      options: Options(
        headers: {'X-Hub-Id': hubId},
      ),
    );

    if (response.data['success'] == true) {
      return DashboardResponse.fromJson(response.data['data']);
    } else {
      throw ApiException(response.data['message']);
    }
  }

  Future<List<OwnerHubModel>> fetchOwnerHubs() async {
    final response = await _dio.get('/owner/hubs');
    final List list = response.data['data']['hubs'];
    return list.map((e) => OwnerHubModel.fromJson(e)).toList();
  }

  Future<bool> switchActiveHub(String newHubId) async {
    final response = await _dio.put(
      '/owner/hubs/switch',
      data: {'hubId': newHubId},
    );
    return response.data['success'] == true;
  }
}
```

---

## 7. Error Codes and Edge Cases

| HTTP Status | Error Code | Client Behavior & User Guidance |
| :--- | :--- | :--- |
| **401 Unauthorized** | `TOKEN_EXPIRED` | Clear token, redirect owner to `/login`. |
| **403 Forbidden** | `ROLE_NOT_AUTHORIZED` | Logged in user is not an Owner. Deny dashboard access. |
| **404 Not Found** | `HUB_NOT_FOUND` | Active hub ID invalid. Re-fetch `GET /owner/hubs` and reset active hub. |
| **404 Not Found** | `NO_HUBS_CONFIGURED` | New owner with no reading rooms. Redirect to `/basic-details` onboarding wizard. |
| **422 Unprocessable**| `INVALID_FILTER_PARAMS` | Floor or Zone parameter unrecognized. Revert filter to `All`. |
| **500 Server Error** | `ANALYTICS_CALC_FAILED`| Display cached dashboard metrics with retry banner. |

---

## 8. Summary of Target Routes for Dashboard Widgets

All routes configured on the dashboard widgets map directly to the defined GetX application routes:

| Widget Element | Action / Route Constant | Destination Route Path |
| :--- | :--- | :--- |
| **Hub Switcher Item** | Pop modal & reload dashboard | In-page reactive refresh |
| **Notification Bell** | `provider.toggleNotifications()` | `/owner/notifications` |
| **Help Icon** | Open Support Modal | `/owner/help-support` |
| **Delay / Overdue Card** | `AppRoutes.ownerFeeReminders` | `/owner/fee-reminders` |
| **Total Students Card** | `AppRoutes.ownerStudents` | `/owner-students` |
| **Overdue Amount Card** | `AppRoutes.ownerAdvanceDues` | `/owner-advance-dues` |
| **Today's Collection Card** | `AppRoutes.ownerTransactions` | `/owner-transactions` |
| **Monthly Revenue Card** | `AppRoutes.ownerAnalytics` | `/owner-analytics` |
| **Visit Today Card** | `AppRoutes.ownerAllVisitors` | `/add-visitor` |
| **Quick Action: Add Student** | `AppRoutes.ownerAddStudent` | `/owner-add-student` |
| **Quick Action: Fee Collection** | `AppRoutes.ownerFeeCollection` | `/owner-fee-collection` |
| **Quick Action: Overdue List** | `AppRoutes.ownerFeeReminders` | `/owner/fee-reminders` |
| **Quick Action: Expenses** | `AppRoutes.ownerExpenses` | `/owner-expenses` |
| **Quick Action: Coordinators** | `AppRoutes.manageCoordinators`| `/manage-coordinators` |
| **Floating Action Button** | `AppRoutes.basicDetails` | `/basic-details` |
