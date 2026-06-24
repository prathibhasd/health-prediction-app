// API URL path constants for PlasmaGen 2026.
// Use with ApiService.get / .post / .put:
//   ApiService.get(UrlApi.reportVisitsDay, queryParams: {'date': '2026-03-16'})

class UrlApi {
  UrlApi._();

  // ── Auth ────────────────────────────────────────────────────────────────────
  static const String login = '/auth/login';
  static const String authMe = '/auth/me';

  // ── Report Visits (Phase 5) ─────────────────────────────────────────────────
  static const String reportVisitsVisits = '/report-visits/visits';
  static const String reportVisitsDay = '/report-visits/day';
  static const String reportVisitsDcrStatus = '/report-visits/dcr-status';
  static const String reportVisitsAddCollection = '/report-visits/collection/add';
  static const String reportVisitsVisitAdd = '/report-visits/visit/add';

  /// PUT /api/report-visits/visit/:visitId
  static String reportVisitsVisitUpdate(String visitId) => '/report-visits/visit/$visitId';
  static const String reportVisitsDcrSubmit = '/report-visits/dcr/submit';

  /// GET / PUT /api/report-visits/collection/:reportId
  static String reportVisitsCollection(int reportId) => '/report-visits/collection/$reportId';

  // ── Expenses (Phase 6) ────────────────────────────────────────────────────
  static const String expenseCategories = '/expenses/categories';
  static const String expenses = '/expenses';
  /// POST multipart — consolidated tour-plan report (items JSON + optional documents).
  static const String expensesReportBatch = '/expenses/report-batch';
  static const String expensesExport = '/expenses/export';

  /// GET / PUT / DELETE /api/expenses/:id
  static String expense(int id) => '/expenses/$id';

  /// GET /api/expenses/review?tourPlanId=X  (CA/RBE — no user filter)
  static const String expensesReview = '/expenses/review';

  /// PATCH /api/expenses/:id/approve
  static String expenseApprove(int id) => '/expenses/$id/approve';

  /// PATCH /api/expenses/:id/reject
  static String expenseReject(int id) => '/expenses/$id/reject';

  /// GET /api/tour-plans — list of tour plans for the current user (selector)
  static const String tourPlans = '/tour-plans';

  // ── Entity Feature Settings ───────────────────────────────────────────────

  /// GET /api/entity-feature-settings/:role_id
  static String entityFeatureSettings(int roleId) => '/entity-feature-settings/$roleId';

  /// POST /api/entity-feature-settings
  static const String entityFeatureSettingsSave = '/entity-feature-settings';

  // ── Non-Field Work ────────────────────────────────────────────────────────
  static const String nonFieldWork = '/non-field-work';

  /// GET /api/non-field-work/:id
  static String nonFieldWorkDetail(int id) => '/non-field-work/$id';

  // ── TP Collection Requests ────────────────────────────────────────────────
  static const String tpCollectionRequests = '/tp-collection-requests';

  /// GET /api/tp-collection-requests/:id
  static String tpCollectionRequest(int id) => '/tp-collection-requests/$id';

  // ── TP Expenses ───────────────────────────────────────────────────────────
  static const String tpExpenses = '/tp-expenses';

  /// GET /api/tp-expenses?dcrSubmissionId=X
  static String tpExpensesByDcr(int dcrId) => '/tp-expenses?dcrSubmissionId=$dcrId';

  /// GET /api/tp-expenses/:id
  static String tpExpense(int id) => '/tp-expenses/$id';
  static const String tpExpensesTravelModes = '/tp-expenses/travel-modes';

  // ── DCR Approvals (Phase 7) ────────────────────────────────────────────────
  static const String dcrApprovals = '/dcr-approvals';

  /// GET /api/dcr-approvals/pending-submits
  static const String dcrPendingSubmits = '/dcr-approvals/pending-submits';

  /// PATCH /api/dcr-approvals/:id/final-submit
  static String dcrFinalSubmit(int id) => '/dcr-approvals/$id/final-submit';

  /// GET /api/dcr-approvals/:id
  static String dcrApproval(int id) => '/dcr-approvals/$id';

  /// PATCH /api/dcr-approvals/:id/approve
  static String dcrApprove(int id) => '/dcr-approvals/$id/approve';

  /// PATCH /api/dcr-approvals/:id/reject
  static String dcrReject(int id) => '/dcr-approvals/$id/reject';

  /// PATCH /api/dcr-approvals/bulk-approve
  static const String dcrBulkApprove = '/dcr-approvals/bulk-approve';

  // ── Profile (Phase 9) ──────────────────────────────────────────────────────

  /// GET / PUT /api/profile
  static const String profile = '/profile';

  /// POST /api/profile/avatar
  static const String profileAvatar = '/profile/avatar';

  /// POST /api/profile/cover
  static const String profileCover = '/profile/cover';

  /// GET /api/profile/stats
  static const String profileStats = '/profile/stats';

  /// GET /api/profile/app-version?platform=ios|android|web
  static const String profileAppVersion = '/profile/app-version';

  // ── Attendance (Phase 9) ────────────────────────────────────────────────────

  /// POST /api/attendance/checkin
  static const String attendanceCheckIn = '/attendance/checkin';

  /// POST /api/attendance/checkout
  static const String attendanceCheckOut = '/attendance/checkout';

  /// GET /api/attendance/today
  static const String attendanceToday = '/attendance/today';

  /// GET /api/attendance/summary?month=YYYY-MM
  static const String attendanceSummary = '/attendance/summary';

  /// GET /api/attendance/team?date=YYYY-MM-DD
  static const String attendanceTeam = '/attendance/team';

  /// GET /api/attendance?month=YYYY-MM
  static const String attendance = '/attendance';

  // ── Entity Management (Registration Module) ──────────────────────────────

  /// GET /api/entities  (query: page, limit, status)
  static const String entities = '/entities';

  /// GET /api/entity-types
  static const String entityTypes = '/entity-types';

  /// GET /api/entities/parents
  static const String entityParents = '/entities/parents';

  /// GET /api/entities/:id
  static String entity(int id) => '/entities/$id';

  // ── Location (States + Cities re-exports for convenience) ────────────────

  /// GET /api/states
  static const String states = '/states';

  /// GET /api/states/:id/cities
  static String stateCities(int stateId) => '/states/$stateId/cities';

  // ── Users (User Management) ───────────────────────────────────────────────

  /// GET /api/users  POST /api/users
  static const String users = '/users';

  /// GET / PUT /api/users/:id
  static String user(int id) => '/users/$id';

  // ── Roles ─────────────────────────────────────────────────────────────────

  /// GET /api/roles
  static const String roles = '/roles';

  // ── Countries ─────────────────────────────────────────────────────────────

  /// GET /api/countries
  static const String countries = '/countries';

  // ── City Master ───────────────────────────────────────────────────────────

  /// GET /api/cities  POST /api/cities
  static const String cities = '/cities';

  /// GET / PUT / DELETE /api/cities/:id
  static String cityById(int id) => '/cities/$id';

  // ── Warehouse Onboarding ──────────────────────────────────────────────────

  /// GET / POST /api/onboard/warehouses
  static const String warehouses = '/onboard/warehouses';

  /// GET / PUT / DELETE /api/onboard/warehouses/:id
  static String warehouse(int id) => '/onboard/warehouses/$id';

  // ── Reports ───────────────────────────────────────────────────────────────

  /// POST /api/reports/periodic-work-summary
  static const String periodicWorkSummary = '/reports/periodic-work-summary';

  /// POST /api/reports/user-collection-summary
  static const String userCollectionSummary = '/reports/user-collection-summary';

  /// POST /api/reports/bb-city-collections
  static const String bbCityCollectionsSummary = '/reports/bb-city-collections';

  /// POST /api/reports/tour-planner-datewise-summary
  static const String tourPlannerDatewiseSummary = '/reports/tour-planner-datewise-summary';

  /// POST /api/reports/user-expenses-summary
  static const String userExpensesSummary = '/reports/user-expenses-summary';

  /// POST /api/reports/dcr-summary
  static const String dcrSummary = '/reports/dcr-summary';

  /// POST /api/reports/dcr-expenses-summary
  static const String dcrExpensesSummary = '/reports/dcr-expenses-summary';

  /// POST /api/reports/checkin-checkout-summary
  static const String checkInCheckOutSummary = '/reports/checkin-checkout-summary';

  // ── User Locations (Phase 10) ──────────────────────────────────────────────

  /// GET /api/user-locations?user_id=X&date=YYYY-MM-DD
  static const String userLocations = '/user-locations';

  /// GET /api/users/executives-list — field-agent users for report dropdowns
  static const String executivesList = '/users/executives-list';

  /// GET /api/blood-banks — reference blood banks list for dropdowns
  static const String bloodBanksList = '/blood-banks';

  // ── User Report Mapping ───────────────────────────────────────────────────

  /// GET / POST /api/user-report-mappings
  static const String userReportMappings = '/user-report-mappings';

  // ── Work Location Mapping ─────────────────────────────────────────────────

  /// GET / POST /api/work-location-mappings
  static const String workLocationMappings = '/work-location-mappings';

  // ── KM Mapping ────────────────────────────────────────────────────────────

  /// GET /api/km-mapping/list
  static const String kmMappingList = '/km-mapping/list';

  /// GET /api/km-mapping/roles
  static const String kmMappingRoles = '/km-mapping/roles';

  /// GET /api/km-mapping/users-by-role?role_id=X[&exclude_except=Y]
  static const String kmMappingUsersByRole = '/km-mapping/users-by-role';

  /// POST /api/km-mapping/create
  static const String kmMappingCreate = '/km-mapping/create';

  /// PUT /api/km-mapping/update/:id
  static String kmMappingUpdate(int id) => '/km-mapping/update/$id';

  /// DELETE /api/km-mapping/delete/:id
  static String kmMappingDelete(int id) => '/km-mapping/delete/$id';

  // ── Collection Requests (Logistic Admin) ─────────────────────────────────

  /// GET /api/collection-requests/list
  static const String collectionRequestsList = '/collection-requests/list';

  /// GET /api/collection-requests/detail/:id
  static String collectionRequestDetail(int id) => '/collection-requests/detail/$id';

  /// GET /api/collection-requests/warehouses
  static const String collectionRequestWarehouses = '/collection-requests/warehouses';

  /// GET /api/collection-requests/transport-partners
  static const String collectionRequestTransportPartners = '/collection-requests/transport-partners';

  /// POST /api/collection-requests/add-vehicle
  static const String collectionRequestAddVehicle = '/collection-requests/add-vehicle';

  // ── Collection Warehouses (Logistic Admin) ───────────────────────────────

  /// GET /api/collection-warehouses/list
  static const String collectionWarehousesList = '/collection-warehouses/list';

  /// GET /api/collection-warehouses/tour-plan-details/:id
  static String collectionWarehouseTourPlanDetails(int id) => '/collection-warehouses/tour-plan-details/$id';

  /// GET /api/collection-warehouses/transfer-stats/:id
  static String collectionWarehouseTransferStats(int id) => '/collection-warehouses/transfer-stats/$id';

  /// POST /api/collection-warehouses/transfer
  static const String collectionWarehouseTransfer = '/collection-warehouses/transfer';

  /// GET /api/plant-warehouses/list
  static const String plantWarehousesList = '/plant-warehouses/list';

  /// GET /api/plant-warehouses/transfer-details/:plantWarehouseId
  static String plantWarehouseTransferDetails(int id) => '/plant-warehouses/transfer-details/$id';

  /// DELETE /api/plant-warehouses/transfer/:transferId
  static String plantWarehouseDeleteTransfer(int id) => '/plant-warehouses/transfer/$id';

  // ── Manage Collections (Logistic Admin) ──────────────────────────────────

  /// POST /api/manage-collections/list
  static const String manageCollectionsList = '/manage-collections/list';

  // ── Blood Bank Onboarding ─────────────────────────────────────────────────

  /// GET /api/bloodbanks  POST /api/bloodbanks
  static const String bloodBanks = '/bloodbanks';

  /// GET / PUT / DELETE /api/bloodbanks/:id
  static String bloodBank(int id) => '/bloodbanks/$id';

  // ── T&E Policy Configuration Engine (Migration 025) ───────────────────────

  /// POST /api/policy/company/create
  static const String policyCreate = '/policy/company/create';

  /// GET /api/policy/config/:company_id
  static String policyConfig(int companyId) => '/policy/config/$companyId';

  /// PUT /api/policy/config/:company_id  (alias — same path)
  static String policyConfigUpdate(int companyId) => '/policy/config/$companyId';

  /// POST /api/policy/config/:company_id/activate
  static String policyActivate(int companyId) => '/policy/config/$companyId/activate';

  /// GET /api/policy/versions/:company_id
  static String policyVersions(int companyId) => '/policy/versions/$companyId';

  /// GET /api/policy/audit/:company_id  (query: page, limit, action, table_name)
  static String policyAudit(int companyId) => '/policy/audit/$companyId';

  /// POST /api/policy/exception
  static const String policyException = '/policy/exception';

  /// PATCH /api/policy/config/:company_id/draft  (auto-save wizard draft)
  static String policyDraft(int companyId) => '/policy/config/$companyId/draft';

  /// GET /api/policy/templates/plasmagen  (pre-filled default config)
  static const String policyTemplate = '/policy/templates/plasmagen';

  /// GET /api/policy/templates/plasmagen/allowance-rates
  /// Returns array of { level_number, hq_daily_rate, ex_hq_daily_rate, fuel_rate_per_km, fuel_claimable_zones }
  static const String policyAllowanceDefaults = '/policy/templates/plasmagen/allowance-rates';

  // ── Mobile policy APIs ────────────────────────────────────────────────────

  /// GET /api/policy/active
  static const String policyActive = '/policy/active';

  /// GET /api/policy/version
  static const String policyVersion = '/policy/version';

  /// GET /api/policy/entitlement
  static const String policyEntitlement = '/policy/entitlement';

  /// POST /api/policy/validate
  static const String policyValidate = '/policy/validate';

  /// GET /api/policy/expense-types
  static const String policyExpenseTypes = '/policy/expense-types';

  /// GET /api/policy/approval-chain?amount=X[&expense_type_code=Y]
  static const String policyApprovalChain = '/policy/approval-chain';

  /// GET /api/policy/date-entitlement?date=YYYY-MM-DD[&lat=X&lng=Y]
  static const String policyDateEntitlement = '/policy/date-entitlement';

  // ── Sunday travel ─────────────────────────────────────────────────────────

  /// POST /api/tp-expenses/sunday-travel
  static const String tpExpensesSundayTravel = '/tp-expenses/sunday-travel';

  // ── Tour plan check ───────────────────────────────────────────────────────

  /// GET /api/tour-plans/check?date=YYYY-MM-DD
  static const String tourPlanCheck = '/tour-plans/check';

  // ── Zone-aware submit ─────────────────────────────────────────────────────

  /// POST /api/expenses/submit
  static const String expensesSubmit = '/expenses/submit';

  /// POST /api/expenses/overnight-request
  static const String expensesOvernightRequest = '/expenses/overnight-request';

  /// POST /api/te/files  (multipart, field name: 'file')
  static const String teFilesUpload = '/te/files';

  /// GET /api/expenses/flat-rate-used?month=YYYY-MM
  static const String expensesFlatRateUsed = '/expenses/flat-rate-used';

  /// GET /api/expenses/frequency-check?employee_id=X&month=YYYY-MM
  /// Returns: { flat_rate_used, multi_city_used, team_engagement_quarter_used }
  static const String expensesFrequencyCheck = '/expenses/frequency-check';

  /// GET /api/tp-expenses/:id   (full claim detail)
  static String claimDetail(String id) => '/tp-expenses/$id';

  /// PUT /api/tp-expenses/:id/resubmit
  static String claimResubmit(String id) => '/tp-expenses/$id/resubmit';

  // ── Multi-City Personal Vehicle ───────────────────────────────────────────
  static const String multiCityEligibility = '/expenses/multi-city/eligibility';
  static const String multiCitySubmit = '/expenses/multi-city/submit';

  // ── Team Engagement ───────────────────────────────────────────────────────
  static const String teamEngagementQuota = '/team-engagement/quota';
  static const String teamEngagementPreApproval = '/team-engagement/pre-approval';
  static String teamEngagementPreApprovalById(String id) => '/team-engagement/pre-approval/$id';
  static const String teamEngagementSubmit = '/team-engagement/submit';
  static const String teamEngagementAdminList = '/team-engagement/admin/list';
  static String teamEngagementAdminApprove(String id) => '/team-engagement/admin/pre-approval/$id/approve';
  static String teamEngagementAdminReject(String id) => '/team-engagement/admin/pre-approval/$id/reject';

  // ── Air Travel (Air Ticket Request) ─────────────────────────────────────────
  static const String airTicketRequestSubmit = '/air-ticket-request';
  static const String airTicketRequests = '/air-ticket-request';
  static String airTicketRequestDetail(int id) => '/air-ticket-request/$id';
  static String airTicketRequestUpdate(int id) => '/air-ticket-request/$id';
  static const String airTicketRequestCOOPending = '/air-ticket-request/urgent/pending-coo';
  static String airTicketRequestCOOApprove(int id) => '/approvals/air_ticket_request:$id/coo-approve';
  static String airTicketRequestCOOReject(int id) => '/approvals/air_ticket_request:$id/coo-reject';

  // ── COO Approvals ──────────────────────────────────────────────
  static const String cooPending = '/approvals/coo-pending';
  static String cooApprove(String id) => '/approvals/$id/coo-approve';
  static String cooReject(String id) => '/approvals/$id/coo-reject';
  static String cooDismissFlag(String id) => '/approvals/$id/dismiss-flag';
  static const String cooLateSubmissionRequest = '/approvals/late-submission/request';

  // ── Notifications ──────────────────────────────────────────────
  static const String notificationsList = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static String notificationMarkRead(int id) => '/notifications/$id/read';
  static const String notificationsMarkAllRead = '/notifications/mark-all-read';

  // ── Dynamic Entitlement Engine ─────────────────────────────────
  /// POST /api/entitlement
  /// Calculate travel entitlements based on designation, distance, city type, and flags
  static const String entitlementCalculate = '/entitlement';

  /// GET /api/entitlement/metro-cities
  /// List of metro cities for reference
  static const String entitlementMetroCities = '/entitlement/metro-cities';
}
