# PlasmaGen 2026 — Practical & Technical Q&A Documentation

> **Project:** PlasmaGen 2026 — Field Sales Management Platform  
> **Stack:** Flutter (mobile/tablet/web) + Node.js/Express + PostgreSQL  
> **Domain:** Plasma / blood collection field operations, logistics, and travel & expense (T&E) management

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Practical / Feature-Based Questions](#2-practical--feature-based-questions)
3. [Technical Questions](#3-technical-questions)
4. [Setup & Deployment](#4-setup--deployment)
5. [Quick Reference](#5-quick-reference)

---

## 1. Project Overview

PlasmaGen 2026 is an enterprise field-sales platform for the plasma collection industry. Field agents plan tours, visit blood banks, report daily visits (DCR), submit expenses, and managers approve workflows. Logistics admins handle collection vehicles and warehouse transfers. Admins onboard entities, configure T&E policy, and run operational reports.

**Repository structure:**

| Folder | Purpose |
|--------|---------|
| `flutter_app/` | Flutter client (~306 Dart files) |
| `backend/` | Express REST API (port 3000) |
| `database/` | PostgreSQL schema + migrations |

---

## 2. Practical / Feature-Based Questions

### 2.1 Authentication & Roles

**Q1. What is PlasmaGen 2026 used for?**  
**A:** It manages end-to-end field operations for plasma/blood collection companies: tour planning, visit reporting, DCR approvals, expense claims, logistics (collection requests & warehouses), admin onboarding, and analytics reports.

**Q2. What user roles exist in the system?**  
**A:**

| Role ID | Role Name | Category | Typical Access |
|---------|-----------|----------|----------------|
| 1 | Super Admin | Admin | Full registration, entities, users, reports, T&E policy |
| 2 | Company Admin | Admin | Blood bank/warehouse onboarding, tour planner admin, mappings, approvals |
| 3 | Director | Admin | Admin-style reports and management |
| 6 | Regional Business Executive (RBE) | Field Manager | Team tour planner, DCR/expense approvals |
| 7 | Logistics Admin | Operations | Collection requests, manage collections, warehouses |
| 8 | Sourcing Agent | Field Agent | Tour plans, visits, report visits, expenses |
| 9 | Collecting Agent | Field Agent | Visits, collections, expenses |
| 11 | Both Agents | Field Agent | Combined sourcing + collecting menus |
| 18 | Company Supervisor | Supervisor | Manager approvals |
| 19 | Assistant Manager | Manager | Manager approvals |

**Q3. What are the default test login credentials?**  
**A:** All seed users use password `password`. Examples:
- `admin` — Super Admin
- `rahul.sharma` — Sourcing Agent
- `meena.joshi` — RBE (Regional Business Executive)
- `deepa.iyer` — Logistics Admin

**Q4. Does the app capture GPS on login?**  
**A:** Yes, on mobile devices the login flow can send latitude/longitude to the backend during authentication for location-aware operations.

**Q5. How does sign-out work?**  
**A:** The sidebar logout clears the JWT token (`pg_token`) and user JSON (`pg_user`) from `SharedPreferences`, then redirects to `/login`.

---

### 2.2 Dashboard & Attendance

**Q6. What can a field agent do from the Dashboard?**  
**A:** View role-aware stats, check in/check out, toggle non-field work, see tour-plan guard for the day, and access quick navigation to core modules (tour plans, visits, expenses).

**Q7. How does check-in / check-out work?**  
**A:** Agents check in from the dashboard. The backend records GPS coordinates, address, optional selfie, device info, and notes. Check-out calculates duration in minutes. Background location tracking can start after check-in.

**Q8. Can managers see team attendance?**  
**A:** Yes. Reports include **Check In–Check Out Summary** (`/reports/checkin`) and profile/attendance views support monthly summaries for team visibility.

**Q9. What is "Non-Field Work"?**  
**A:** A mode for agents doing office/admin work instead of field visits. Company Admins manage non-field work entries via Tour Planner admin (`/onboard/tour-planner/non-field`).

---

### 2.3 Tour Planning

**Q10. What is a Tour Plan?**  
**A:** A scheduled plan of field activity for an agent over a date range, covering cities and visit types (collection or sourcing). It is the foundation for visits, DCR, and tour-plan-linked expenses.

**Q11. Who can create tour plans?**  
**A:**
- **Sourcing Agents** can create their own tour plans (`/tour-plan`, Create Tour Plan menu).
- **Company Admin / RBE** can create and manage team tour plans via admin Tour Planner (`/onboard/tour-planner/create`, `/manage`).

**Q12. What is the difference between Collection and Sourcing tour plans?**  
**A:**
- **Collection** — visits to collect plasma units from blood banks.
- **Sourcing** — visits to develop new supply relationships with blood banks.

Routes: `/tour-plan/add/collection` and `/tour-plan/add/sourcing`.

**Q13. What is the Agent Calendar?**  
**A:** A calendar view (`/tour-plan/agent/calendar`) showing planned visits and tour-plan activity per agent.

**Q14. What are Pending Documents in tour planning?**  
**A:** Documents that agents or admins must upload/complete before a tour plan or visit is considered fully compliant (managed via `/api/pending-documents`).

---

### 2.4 Visits & Daily Reporting

**Q15. What visit types are supported?**  
**A:** Four types (from `VisitType` enum):
- **Collection** — plasma pickup
- **Sourcing** — new blood bank development
- **Replacement** — replacement visits
- **Emergency** — urgent visits

**Q16. What is the difference between "Manage Visits" and "Report Visits"?**  
**A:**
- **Manage Visits** (`/visits/manage`) — view/edit planned visits from the tour plan.
- **Report Visits** (`/visits/report`) — submit daily visit reports (DVR), collection entries, travel details, and calendar-based day views.

**Q17. What data is captured in a daily visit report?**  
**A:** Visit details per facility (blood bank), contact person, time, outcome, units collected, GPS coordinates, notes, travel information, and collection-specific data.

**Q18. Can visits be edited after creation?**  
**A:** Yes. Routes include `/visits/report/edit`, `/visits/detail/:id`, and DCR editing at `/visits/dcr/:id`.

---

### 2.5 DCR (Daily Call Report)

**Q19. What is a DCR?**  
**A:** A **Daily Call Report** — a formal submission summarizing all visits and activities for a day, sent for manager approval. It links tour plans, visit line items, and optionally expenses.

**Q20. What is the DCR approval workflow?**  
**A:** Two-level approval (migration 016):

```
Agent submits DCR
    → Manager approves/rejects (manager_status)
    → Company Admin approves/rejects (ca_status)
    → Final status synced to daily_visit_reports
```

Additional flows:
- **Final Submit** — CA can move a `pending` DCR to `submitted`.
- **Bulk approve** — managers can approve multiple DCRs at once.

**Q21. Who can approve DCRs?**  
**A:** Manager roles (Super Admin, Company Admin, Director, RBE, Company Supervisor, Assistant Manager). Field agents see DCR Approvals menu but primarily submit; managers review at `/dcr/approvals` or admin Tour Planner DCR section.

**Q22. What happens when a DCR is approved?**  
**A:** `dcr_submissions.status` becomes `approved`, `approved_at` and `reviewed_by` are set, and `daily_visit_reports.dcr_status` is updated so the field agent's screen reflects the new status.

**Q23. Can managers review expenses attached to a DCR?**  
**A:** Yes. Route `/dcr/approvals/detail/:dcrId/expenses` allows expense review per DCR submission.

**Q24. What is "Pending DCR Submit"?**  
**A:** A Company Admin queue (`/onboard/tour-planner/pending-dcr`) for DCRs that are created but not yet final-submitted for the approval pipeline.

---

### 2.6 Expenses (Multiple Systems)

**Q25. How many expense systems exist and why?**  
**A:** Three parallel systems serve different business needs:

| System | Route Prefix | Purpose |
|--------|--------------|---------|
| **Tour-Plan Expenses** | `/expenses` | Expenses tied to a specific tour plan (fuel, food, tolls, etc.) |
| **TP Expenses** | `/api/tp-expenses` | Travel expenses linked to DCR/tour-plan submissions |
| **T&E Claims** | `/expenses/te`, `/expense/*` | Formal Travel & Entertainment claims (HQ/Ex-HQ/Outstation) |

**Q26. How do tour-plan expenses work?**  
**A:** Agent selects a tour plan → adds expense line items with category, amount, GST, date → attaches receipts (via `ExpenseReportAttachmentsSection`) → can batch-submit an expense report for approval.

**Q27. What file attachments are supported for expenses?**  
**A:** Multi-file picker (`file_picker`) for receipts/bills. Files are uploaded via multipart API and stored in `expense_documents` table (migration 020) with `file_url` and `file_name`.

**Q28. What are T&E expense zones (HQ, Ex-HQ, Outstation)?**  
**A:** Zones are determined by one-way travel distance:
- **HQ** — 0–50 km
- **Ex-HQ** — 50–150 km
- **Outstation** — >150 km

Each zone has different allowance limits based on designation and city type (Metro vs Non-Metro).

**Q29. What is the T&E expense submission flow?**  
**A:**
1. Open T&E dashboard (`/expense/dashboard`)
2. Choose claim type: HQ (`/expense/hq`), Ex-HQ (`/expense/exhq`), or Outstation (`/expense/outstation`)
3. Policy validation runs (6 layers — see Technical section)
4. Submit claim → enters approval queue
5. Track status at `/expense/:claimId/status`

**Q30. What is Multi-City Personal Vehicle claim?**  
**A:** A specialized T&E flow (`/expense/multi-city`) for agents traveling across multiple cities using a personal vehicle, with dedicated backend route `/api/expenses/multi-city`.

**Q31. How does expense approval work for managers?**  
**A:** Managers access `/approvals/expenses` (pending queue). They can approve, reject, or flag individual line items. COO-level approvals exist for high-value or urgent items at `/approvals/coo`.

**Q32. What is Team Engagement expense?**  
**A:** Pre-approved team engagement events (meetings, team activities) with a separate claim flow at `/team-engagement` and `/team-engagement/claim`. Policy treats these as a special entitlement category.

**Q33. How does Air Travel work?**  
**A:** Agents submit air ticket requests (`/air-travel/new`). Requests go through approval; urgent requests can require COO approval. Details view at `/air-travel/detail/:id`.

**Q34. Is GST validated on expenses?**  
**A:** Yes. Both frontend (`utils/gst_validator.dart`) and backend (`utils/gstValidator.js`) validate GST number format. T&E policy Layer 4 checks document presence and GST regex.

**Q35. What is Lodging & Boarding?**  
**A:** Admin and user views for lodging/boarding allowances, typically part of outstation T&E entitlements (lodging limit + boarding limit per night).

---

### 2.7 T&E Policy & Entitlements

**Q36. What is the T&E Policy Wizard?**  
**A:** An admin configuration tool (`/policy/te-config`, `/policy/wizard`) to set allowance rate matrices by designation, zone, and city type. Supports activation, audit trail, and step-by-step setup.

**Q37. How are entitlements calculated?**  
**A:** Based on:
- **Designation** (role name)
- **Distance** (one-way km)
- **City type** (Metro / Non-Metro)
- **Special flags** (meeting, team engagement, plasma transport, multi-city)

The backend `entitlementService.js` returns zone, daily allowance, lodging/boarding limits, flat rate, and applicable rules.

**Q38. Can expenses exceed policy limits?**  
**A:** The system generates **warnings** (not hard blocks in all cases) when amounts exceed entitlement limits. Managers see flagged items during approval. Sunday travel also triggers a warning.

**Q39. Is policy available offline?**  
**A:** Yes. Policy is cached locally in **Hive** (`PolicyCacheService`). On startup, if logged in and no cache exists, the app fetches policy from API. FCM `POLICY_UPDATE` messages trigger cache refresh.

---

### 2.8 Logistics (Logistics Admin — Role 7)

**Q40. What can a Logistics Admin do?**  
**A:**
- **Collection Requests** — request vehicles/transport for plasma collection
- **Manage Collections** — track and manage active collection runs
- **Collection Warehouses** — manage intermediate collection storage facilities
- **Plant Warehouses** — manage plant-level warehouse transfers

**Q41. What is a TP Collection Request?**  
**A:** Tour-plan-linked collection requests managed by Company Admin at `/onboard/tour-planner/collection` and by Logistics Admin under TP Collections menu.

---

### 2.9 Admin, Onboarding & Master Data

**Q42. What can Super Admin do that Company Admin cannot?**  
**A:** Super Admin manages **Entity registration** (companies, blood banks, hospitals, etc.) and full user CRUD. Company Admin focuses on onboarding (blood banks, warehouses), tour planner admin, mappings, and operational reports — without entity-level registration.

**Q43. What master data can be configured?**  
**A:**
- **City Master** (`/master/cities`)
- **Entity Feature Settings** — toggle features per entity
- **User Report Mapping** — which reports each user can access
- **Work Location Mapping** — map users to work locations
- **KM Mapping** — distance mappings for entitlement calculation
- **States, Countries, Warehouses, Transport Partners, Core Sourcing Blood Banks**

**Q44. How is blood bank onboarding done?**  
**A:** Company Admin uses `/onboard/blood-banks` to register new blood banks with address, contact, licensing, and operational details. API: `/api/bloodbanks`.

**Q45. How is warehouse onboarding done?**  
**A:** Via `/onboard/warehouses`. API: `/api/onboard/warehouses`. Supports collection and plant warehouse types.

---

### 2.10 Reports

**Q46. What reports are available?**  
**A:**

| Report | Route | Description |
|--------|-------|-------------|
| Periodic Work Summary | `/reports/periodic` | Agent activity over a period |
| Blood Banks | `/reports/blood-banks` | Blood bank listing/stats |
| User Collections | `/reports/user-collections` | Per-user collection data |
| BB / City Collections | `/reports/bb-city-collections` | Collections by blood bank and city |
| Tour Planner Datewise | `/reports/tour-planner` | Tour plans by date |
| User Expenses | `/reports/user-expenses` | Expense summary per user |
| DCR Summary | `/reports/dcr-summary` | DCR submission stats |
| DCR with Expenses | `/reports/dcr-expenses` | DCRs including linked expenses |
| User Live Locations | `/reports/live-locations` | Real-time agent GPS |
| Check In–Check Out | `/reports/checkin` | Attendance summary |

**Q47. Can reports be exported?**  
**A:** Yes. The `excel` package is used for Excel export in applicable report screens.

---

### 2.11 Profile & Notifications

**Q48. What is on the Profile page?**  
**A:** Avatar, cover image, user stats, app version, and personal details. Profile images are uploaded via `/api/profile`.

**Q49. How do push notifications work?**  
**A:** Firebase Cloud Messaging (FCM) delivers push notifications. Types include policy updates (`POLICY_UPDATE`) and general in-app notifications via `/api/notifications`.

**Q50. What is shown on different screen sizes?**  
**A:** The app is responsive:
- **Mobile** — full-screen pages with drawer navigation
- **Tablet/Web** — persistent `FuturisticSidebar` in `WebShellPage` shell layout
- Views are often split into `_mobile`, `_tablet`, `_web` variants

---

## 3. Technical Questions

### 3.1 Architecture

**Q1. What is the overall architecture?**  
**A:** Three-tier architecture:
```
Flutter Client  →  REST API (Express)  →  PostgreSQL
     ↓                    ↓
SharedPreferences     JWT Auth
Hive (policy cache)   Multer (uploads)
Firebase (FCM)
```

**Q2. What architectural pattern does the Flutter app use?**  
**A:** **Page/View separation:**
- `pages/` — StatefulWidget containers (API calls, business logic, timers)
- `views/` — Presentation UI (often split by device: mobile/tablet/web)
- `go_router` for declarative navigation with `ShellRoute` for authenticated layout

**Q3. What state management is used?**  
**A:** Primarily **StatefulWidget + setState**. One `ChangeNotifier` exists for T&E (`ExpenseDashboardNotifier`). No Provider, Riverpod, Bloc, or GetX.

**Q4. How is authentication implemented?**  
**A:**
- Backend: `POST /api/auth/login` → bcrypt password verify → JWT issued
- Client: JWT stored as `pg_token` in SharedPreferences
- Protected routes: `Authorization: Bearer <token>` header
- Router guard: `AppRouter._authRedirect` checks token; unauthenticated users → `/login`

**Q5. How are API endpoints organized?**  
**A:** Centralized in `flutter_app/lib/url_api.dart` (~445 lines of path constants). All HTTP calls go through `ApiService` static class (GET/POST/PUT/PATCH/DELETE + multipart upload).

---

### 3.2 Flutter Client

**Q6. What Flutter/Dart version is required?**  
**A:** Flutter `>=3.5.2`, Dart `>=3.0.0 <4.0.0` (from `pubspec.yaml`).

**Q7. What are the key Flutter dependencies?**  
**A:**

| Package | Purpose |
|---------|---------|
| `go_router` ^14 | Navigation & deep linking |
| `http` ^1.2 | REST client |
| `shared_preferences` ^2.3 | Session storage |
| `hive` ^2.2 | Offline policy cache |
| `firebase_core` + `firebase_messaging` | Push notifications |
| `google_maps_flutter` | Maps in visits/reports |
| `location` + `permission_handler` | GPS & permissions |
| `fl_chart` | Dashboard charts |
| `table_calendar` | Calendar views |
| `image_picker` + `file_picker` | Attachments |
| `excel` | Report export |
| `cached_network_image` | Image caching |

**Q8. How does the API base URL work across platforms?**  
**A:** `ApiService.baseUrl` logic:
- **Web:** `http://localhost:3000/api`
- **Android (default):** `http://10.244.33.67:3000/api` (LAN IP for physical device)
- **Production:** `https://api.plasmagen.in/api` (when `_isProduction = true`)
- **Override:** `SharedPreferences` key `api_base_url_override` for custom URL

**Q9. How does routing work?**  
**A:** `go_router` with 70+ named routes. Structure:
- `/login` — outside shell (no sidebar)
- `ShellRoute` → `WebShellPage` wraps all authenticated routes
- Path parameters: e.g. `/visits/detail/:id`, `/expenses/plan/:planId`

**Q10. How is responsive layout handled?**  
**A:** `DeviceHelper` and `layout_breakpoints.dart` detect screen size. `WebShellPage` shows sidebar on web/tablet; mobile uses full-screen with drawer.

**Q11. How are data models structured?**  
**A:** 24 hand-written model files in `lib/models/` with `fromJson`/`toJson`. No code generation (`freezed`/`json_serializable`). Hive type adapters exist for `PolicyModel`, `EntitlementModel`, `ValidationResult`.

**Q12. What is the policy validation engine (client)?**  
**A:** `PolicyValidationService` runs **6 ordered layers:**

| Layer | Check |
|-------|-------|
| 1 | GPS + Haversine → zone classification (HQ/Ex-HQ/Outstation) |
| 2 | Entitlement lookup from cached policy |
| 3 | Per-component amount caps (lodging/night, boarding×nights, transit%) |
| 4 | Document presence + GST regex per component type |
| 5 | Frequency caps (async API: `/expenses/frequency-check`) |
| 6 | Approval routing chain (informational, always passes) |

Returns `ValidationResult` with per-layer pass/fail/warn status.

---

### 3.3 Backend (Node.js/Express)

**Q13. What is the backend tech stack?**  
**A:** Node.js, Express ^5.2, PostgreSQL (`pg`), JWT (`jsonwebtoken`), bcrypt (`bcryptjs`), Multer (file uploads), dotenv, nodemon (dev).

**Q14. How are routes mounted?**  
**A:** `backend/src/app.js` mounts ~40 route modules under `/api/*`. Examples:
```
/api/auth, /api/dashboard, /api/tour-plans, /api/report-visits,
/api/dcr-approvals, /api/expenses, /api/tp-expenses, /api/attendance,
/api/policy, /api/entitlement, /api/approvals, /api/notifications, ...
```

**Q15. How does JWT middleware work?**  
**A:** `middleware/auth.js` extracts Bearer token, verifies JWT, attaches `req.user` with `userId`, `roleId`, etc. Applied to protected routes like `/api/profile`, `/api/dashboard`, `/api/attendance`.

**Q16. How are file uploads handled?**  
**A:** Multer middleware stores files in `backend/uploads/`. Static serving at `/uploads`. Expense documents, profile pics, DCR attachments, and odometer photos use multipart upload endpoints.

**Q17. What is the API response convention?**  
**A:** JSON with optional `success` boolean. `ApiService` on the client normalizes HTTP 2xx to success. Errors return `{ success: false, error: "message" }`.

**Q18. How does the entitlement service work (backend)?**  
**A:** `entitlementService.js`:
```javascript
determineZone(distance):
  ≤50 km  → HQ
  ≤150 km → EX_HQ
  >150 km → OUTSTATION
```
Then looks up allowance matrix by designation + zone + metro flag. Special cases: meeting, team engagement, plasma transport, multi-city override standard zones.

**Q19. How does policy validation work (backend)?**  
**A:** `policyValidator.js` checks entitlement limits, Sunday travel, frequency rules, document requirements, and fuel claim rules. Returns `errors` (blocking) and `warnings` (informational).

---

### 3.4 Database (PostgreSQL)

**Q20. What database is used?**  
**A:** PostgreSQL database `plasmagen_2026`. Setup via `database/setup.sql` plus incremental migrations `005` through `020+`.

**Q21. What are the core tables?**  
**A:**

| Table | Purpose |
|-------|---------|
| `users`, `roles` | Authentication & RBAC |
| `entities` | Multi-tenant companies |
| `blood_banks`, `warehouses` | Facility master data |
| `tour_plans`, `visits` | Tour planning |
| `daily_visit_reports`, `collection_reports` | Visit reporting |
| `dcr_submissions`, `dcr_visits`, `dcr_documents` | DCR workflow |
| `expenses`, `expense_documents` | Tour-plan expenses |
| `te_claims` (and related) | T&E claims |
| `attendance` | Check-in/out records |
| `policy_*` tables | T&E policy configuration |
| `collection_requests`, `manage_collections` | Logistics |

**Q22. How is the DCR approval schema designed?**  
**A:** `dcr_submissions` has:
- `status` — overall: pending / submitted / approved / rejected
- `manager_status`, `manager_remarks`, `manager_status_by` — Level 1
- `ca_status`, `ca_remarks`, `ca_status_by` — Level 2 (Company Admin)
- Child tables: `dcr_visits` (line items), `dcr_documents` (attachments)

**Q23. How are migrations managed?**  
**A:** Numbered SQL files in `database/migrations/`. Run sequentially after `setup.sql`. Each migration is idempotent (`IF NOT EXISTS`, `ON CONFLICT`).

---

### 3.5 Security & Integration

**Q24. How are passwords stored?**  
**A:** bcrypt hashed (`$2a$10$...`). Never stored in plain text.

**Q25. Is CORS configured?**  
**A:** Yes. `cors({ origin: '*' })` in `app.js` — open for development. Should be restricted in production.

**Q26. How does live location tracking work?**  
**A:** After check-in, `location_background_manager.dart` can send periodic GPS updates to `/api/user-locations`. Managers view live positions at `/reports/live-locations`.

**Q27. How does Firebase integrate?**  
**A:** `firebase_core` initializes on app start. `firebase_messaging` handles push. Background handler refreshes policy cache on `POLICY_UPDATE` messages. Project ID: `plasmagen-2026`.

**Q28. Is there offline support?**  
**A:** Partial. T&E policy is cached in Hive for offline validation. Most data operations require network connectivity to the REST API.

---

### 3.6 Development & Testing

**Q29. How do you run the project locally?**  
**A:**
```bash
# 1. Database
psql -U postgres -f database/setup.sql
# Run migrations 005–020+ in order

# 2. Backend
cd backend && npm install && npm run dev
# Runs on http://localhost:3000

# 3. Flutter
cd flutter_app && flutter pub get && flutter run
```

**Q30. What testing exists?**  
**A:** Minimal. `flutter_test` and `mockito` are dev dependencies. Only `test/widget_test.dart` exists — no comprehensive test suite yet.

**Q31. What is the Page vs View pattern benefit?**  
**A:** Separates business logic (API, state, timers) from UI rendering. Allows independent mobile/tablet/web view variants without duplicating logic. Example: `DashboardPage` (logic) → `DashboardView` (UI).

**Q32. Why are there two PolicyValidationService files?**  
**A:** `lib/services/policy_validation_service.dart` and `lib/core/services/policy_validation_service.dart` — likely from iterative development. The `core/` version is the more complete implementation with `PolicyService` integration. Consolidation may be pending.

**Q33. What is the commented-out code in main.dart?**  
**A:** A fuller boot sequence (Hive init, policy gate, FCM setup, policy-unavailable blocking screen) exists but is commented. The active `main.dart` uses a simplified path (Firebase + token check). The full policy gate flow is implemented in `PlasmaGenApp` but may not be the active entry point.

---

## 4. Setup & Deployment

### Local Development Checklist

1. Install PostgreSQL, Node.js 18+, Flutter 3.5.2+
2. Create database: `psql -U postgres -f database/setup.sql`
3. Run all migrations in `database/migrations/` sequentially
4. Configure `backend/.env` (DB connection, JWT secret)
5. Start backend: `cd backend && npm run dev`
6. Update Android API URL in `ApiService` if using physical device
7. Run Flutter: `cd flutter_app && flutter run`

### Production Considerations

- Set `ApiService._isProduction = true` for `https://api.plasmagen.in/api`
- Restrict CORS origins
- Use environment variables for JWT secret and DB credentials
- Enable HTTPS on API server
- Configure Firebase for production push certificates

---

## 5. Quick Reference

### Key Files

| File | Purpose |
|------|---------|
| `flutter_app/lib/main.dart` | App entry, Firebase init |
| `flutter_app/lib/router.dart` | All routes (70+) |
| `flutter_app/lib/url_api.dart` | API path constants |
| `flutter_app/lib/core/network/api_service.dart` | HTTP client |
| `flutter_app/lib/views/dashboard/widgets/futuristic_sidebar.dart` | Role-based navigation |
| `backend/src/app.js` | Express app & route mounting |
| `backend/src/middleware/auth.js` | JWT authentication |
| `backend/src/services/entitlementService.js` | T&E entitlement calculator |
| `database/setup.sql` | Initial schema |

### API Base URLs

| Environment | URL |
|-------------|-----|
| Web (dev) | `http://localhost:3000/api` |
| Android (dev) | `http://10.244.33.67:3000/api` |
| Production | `https://api.plasmagen.in/api` |

### Expense Zone Distance Rules

| Zone | Distance (one-way) |
|------|-------------------|
| HQ | 0 – 50 km |
| Ex-HQ | 50 – 150 km |
| Outstation | > 150 km |

### Visit Types

| Type | Color | Purpose |
|------|-------|---------|
| Collection | Blue | Plasma pickup |
| Sourcing | Green | Blood bank development |
| Replacement | Orange | Replacement visit |
| Emergency | Red | Urgent visit |

---

*Document generated from codebase analysis of PlasmaGen 2026. Last updated: June 2026.*
