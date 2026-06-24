import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_typography.dart';
import 'features/auth/login_page.dart';
import 'pages/dashboard/dashboard_page.dart';
import 'pages/dashboard/web_shell_page.dart';
import 'pages/reports/periodic_work_summary_page.dart';
import 'pages/reports/blood_banks_report_page.dart';
import 'pages/reports/user_wise_collection_summary_page.dart';
import 'pages/reports/blood_bank_city_collections_page.dart';
import 'pages/reports/tour_planner_datewise_summary_page.dart';
import 'pages/reports/user_expenses_summary_page.dart';
import 'pages/reports/dcr_summary_page.dart';
import 'pages/reports/dcr_expenses_summary_page.dart';
import 'pages/tour_planner/tour_planner_page.dart';
import 'pages/tour_planner/agent_calendar_page.dart';
import 'pages/tour_planner/add_tour_plan_page.dart';
import 'pages/tour_planner/add_sourcing_tour_plan_page.dart';
import 'models/tour_plan_model.dart' hide CityModel;
import 'pages/manage_visits/manage_visits_page.dart';
import 'pages/manage_visits/manage_visits_detail_page.dart';
import 'pages/manage_visits/ca_manage_visits_page.dart';
import 'pages/expenses/ca_expenses_clearance_page.dart';
import 'pages/tour_planner/tp_collection_requests_page.dart';
import 'pages/dcr/pending_dcr_submit_page.dart';
import 'pages/tour_planner/non_field_work_page.dart';
import 'pages/manage_visits/dcr_edit_page.dart';
import 'pages/report_visits/report_visits_page.dart';
import 'pages/report_visits/report_visits_view_page.dart';
import 'pages/report_visits/update_collections_page.dart';
import 'pages/report_visits/view_collections_page.dart';
import 'pages/report_visits/collections_edit_page.dart';
import 'models/visit_model.dart';
import 'models/collection_report_model.dart';
import 'models/expense_model.dart';
import 'models/dcr_model.dart';
import 'pages/expenses/expenses_page.dart';
import 'pages/expenses/add_expense_page.dart';
import 'pages/expenses/expense_details_page.dart';
import 'pages/expenses/tour_plan_expenses_page.dart';
import 'pages/expenses/tour_plan_expense_report_page.dart';
import 'pages/dcr/dcr_approvals_page.dart';
import 'pages/dcr/dcr_visit_details_page.dart';
import 'pages/dcr/dcr_expenses_page.dart';
import 'pages/profile/profile_page.dart';
import 'pages/tp_expenses/tp_expenses_page.dart';
import 'pages/tp_expenses/add_tp_expense_page.dart';
import 'pages/tp_expenses/expense_approvals_page.dart';
import 'pages/admin/warehouses_page.dart';
import 'pages/admin/transport_partners_page.dart';
import 'pages/admin/core_sourcing_blood_banks_page.dart';
import 'pages/entity/entity_list_page.dart';
import 'pages/entity/entity_form_page.dart';
import 'models/entity_model.dart';
import 'pages/user/user_list_page.dart';
import 'pages/user/user_form_page.dart';
import 'models/user_model.dart';
import 'pages/city/city_list_page.dart';
import 'pages/city/city_form_page.dart';
import 'pages/settings/entity_feature_settings_page.dart';
import 'pages/settings/user_report_mapping_page.dart';
import 'pages/settings/work_location_mapping_page.dart';
import 'pages/settings/user_km_mapping_page.dart';
import 'pages/logistic/collection_requests_page.dart';
import 'pages/logistic/manage_collections_page.dart';
import 'pages/logistic/collection_warehouses_page.dart';
import 'pages/logistic/plant_warehouses_page.dart';
import 'models/reference_models.dart';
import 'pages/blood_bank/blood_bank_list_page.dart';
import 'pages/blood_bank/blood_bank_form_page.dart';
import 'models/blood_bank_onboard_model.dart';
import 'pages/warehouse/warehouse_list_page.dart';
import 'pages/warehouse/warehouse_form_page.dart';
import 'models/warehouse_model.dart';
import 'pages/reports/user_live_location_page.dart';
import 'pages/reports/checkin_checkout_summary_page.dart';
import 'pages/policy/te_policy_page.dart';
import 'pages/policy/policy_config_wizard_page.dart';
import 'pages/policy/allowance_rate_matrix_screen.dart';
import 'pages/settings/settings_page.dart';
import 'views/approvals/manager_approval_queue_screen.dart';
import 'views/approvals/coo_approval_screen.dart';
import 'views/te_expenses/expense_dashboard_screen.dart';
import 'views/te_expenses/date_zone_picker_screen.dart';
import 'views/te_expenses/hq_expense_form_screen.dart';
import 'views/te_expenses/exhq_expense_form_screen.dart';
import 'views/te_expenses/outstation_expense_form_screen.dart';
import 'views/te_expenses/claim_status_screen.dart';
import 'views/te_expenses/team_engagement_claim_screen.dart';
import 'views/te_expenses/multi_city_vehicle_form_screen.dart';
import 'pages/air_travel/air_ticket_list_page.dart';
import 'pages/air_travel/air_ticket_request_form.dart';
import 'pages/air_travel/air_ticket_order_detail_page.dart';
import 'models/entitlement_model.dart';

import 'pages/dashboard/sub_menu_screen.dart';

class AppRouter {
  AppRouter._();

  static final _shellKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  static final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    redirect: _authRedirect,
    errorBuilder: (context, state) => _NotFoundPage(path: state.uri.path),
    routes: [
      GoRoute(
        name: 'login',
        path: '/login',
        builder: (context, state) => LoginPage(
          onLoginSuccess: () => context.goNamed('dashboard'),
        ),
      ),
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => WebShellPage(child: child),
        routes: [
          GoRoute(
            name: 'dashboard',
            path: '/dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            name: 'subMenu',
            path: '/sub-menu',
            builder: (context, state) {
              final args = state.extra as Map<String, dynamic>? ?? {};
              return SubMenuScreen(
                title: args['title'] as String? ?? 'Menu',
                items: (args['items'] as List?)?.cast<SubMenuItem>() ?? [],
              );
            },
          ),
          GoRoute(
            name: 'tourPlan',
            path: '/tour-plan',
            builder: (context, state) => const TourPlannerPage(),
          ),
          GoRoute(
            name: 'agentCalendar',
            path: '/tour-plan/agent/calendar',
            builder: (context, state) {
              final args = state.extra as Map<String, dynamic>?;
              if (args == null) return const TourPlannerPage();
              return AgentCalendarPage(
                agent: args['agent'] as AgentModel,
                month: args['month'] as DateTime,
              );
            },
          ),
          GoRoute(
            name: 'addTourPlan',
            path: '/tour-plan/add/collection',
            builder: (context, state) {
              final args = state.extra as Map<String, dynamic>?;
              if (args == null) return const TourPlannerPage();
              return AddTourPlanPage(
                agent: args['agent'] as AgentModel,
                initialDate: args['date'] as DateTime?,
              );
            },
          ),
          GoRoute(
            name: 'addSourcingTourPlan',
            path: '/tour-plan/add/sourcing',
            builder: (context, state) {
              final args = state.extra as Map<String, dynamic>?;
              if (args == null) return const TourPlannerPage();
              return AddSourcingTourPlanPage(
                agent: args['agent'] as AgentModel,
                initialDate: args['date'] as DateTime?,
              );
            },
          ),
          GoRoute(
            name: 'manageVisits',
            path: '/visits/manage',
            builder: (context, state) => const ManageVisitsPage(),
          ),
          GoRoute(
            name: 'visitDetail',
            path: '/visits/detail/:visitId',
            builder: (context, state) {
              final visit = state.extra as VisitModel?;
              if (visit == null) return const ManageVisitsPage();
              return ManageVisitsDetailPage(visit: visit);
            },
          ),
          GoRoute(
            name: 'dcrEdit',
            path: '/visits/dcr/:visitId',
            builder: (context, state) {
              final visit = state.extra as VisitModel?;
              if (visit == null) return const ManageVisitsPage();
              return DcrEditPage(visit: visit);
            },
          ),
          GoRoute(
            name: 'reportVisits',
            path: '/visits/report',
            builder: (context, state) => const ReportVisitsPage(),
          ),
          GoRoute(
            name: 'reportVisitsDay',
            path: '/visits/report/day',
            builder: (context, state) {
              final date = state.extra as DateTime? ?? DateTime.now();
              return ReportVisitsViewPage(date: date);
            },
          ),
          GoRoute(
            name: 'addCollection',
            path: '/visits/report/add',
            builder: (context, state) {
              final extra = state.extra;
              // extra may be a VisitModel (from ManageVisits) or a DateTime (from ReportVisits)
              final VisitModel visit;
              if (extra is VisitModel) {
                visit = extra;
              } else {
                final date = extra is DateTime ? extra : DateTime.now();
                visit = VisitModel(
                  id: '0',
                  visitDate: date,
                  bloodBankName: '',
                  bloodBankId: '0',
                  city: '',
                  visitType: VisitType.collection,
                  dcrStatus: DCRStatus.draft,
                  purpose: '',
                  notes: '',
                  collectedUnits: 0,
                  targetUnits: 0,
                  donorsContacted: 0,
                  donorsDonated: 0,
                  distanceKm: 0,
                  documents: const [],
                );
              }
              return UpdateCollectionsPage(visit: visit);
            },
          ),
          GoRoute(
            name: 'viewCollection',
            path: '/visits/report/view/:reportId',
            builder: (context, state) {
              final reportId = int.parse(state.pathParameters['reportId']!);
              return ViewCollectionsPage(reportId: reportId);
            },
          ),
          GoRoute(
            name: 'editCollection',
            path: '/visits/report/edit/:reportId',
            builder: (context, state) {
              final report = state.extra as CollectionReportModel?;
              if (report == null) return const ReportVisitsPage();
              return CollectionsEditPage(report: report);
            },
          ),
          GoRoute(
            name: 'expenses',
            path: '/expenses',
            builder: (context, state) => const ExpensesPage(),
          ),
          GoRoute(
            name: 'tourPlanExpenses',
            path: '/expenses/plan/:planId',
            builder: (context, state) {
              final plan = state.extra as TourPlanModel?;
              if (plan == null) return const ExpensesPage();
              return TourPlanExpensesPage(plan: plan);
            },
          ),
          GoRoute(
            name: 'tourPlanExpenseReport',
            path: '/expenses/plan/:planId/report',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final plan = extra['plan'] as TourPlanModel?;
              final categories =
                  (extra['categories'] as List?)?.cast<ExpenseCategoryModel>() ?? <ExpenseCategoryModel>[];
              if (plan == null) return const ExpensesPage();
              return TourPlanExpenseReportPage(plan: plan, categories: categories);
            },
          ),
          GoRoute(
            name: 'addExpense',
            path: '/expenses/add',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final tourPlanId = extra['tourPlanId'] as int?;
              final categories =
                  (extra['categories'] as List?)?.cast<ExpenseCategoryModel>() ?? <ExpenseCategoryModel>[];
              return AddExpensePage(tourPlanId: tourPlanId, categories: categories);
            },
          ),
          GoRoute(
            name: 'expenseDetails',
            path: '/expenses/detail/:expenseId',
            builder: (context, state) {
              final expense = state.extra as ExpenseModel?;
              if (expense == null) return const ExpensesPage();
              return ExpenseDetailsPage(expense: expense);
            },
          ),
          GoRoute(
            name: 'editExpense',
            path: '/expenses/edit/:expenseId',
            builder: (context, state) {
              final expense = state.extra as ExpenseModel?;
              if (expense == null) return const ExpensesPage();
              // Reuse AddExpensePage pre-populated with the existing expense
              return AddExpensePage(
                tourPlanId: expense.tourPlanId,
                categories: const [],
                editExpense: expense,
              );
            },
          ),
          GoRoute(
            name: 'dcrApprovals',
            path: '/dcr/approvals',
            builder: (context, state) => const DcrApprovalsPage(),
          ),
          GoRoute(
            name: 'dcrVisitDetails',
            path: '/dcr/approvals/detail/:dcrId',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              final dcr = extra?['dcr'] as DcrSubmission?;
              final roleId = extra?['roleId'] as int? ?? 8;
              if (dcr == null) return const DcrApprovalsPage();
              return DcrVisitDetailsPage(dcr: dcr, roleId: roleId);
            },
          ),
          GoRoute(
            name: 'dcrExpenses',
            path: '/dcr/approvals/detail/:dcrId/expenses',
            builder: (context, state) {
              final dcrId = int.parse(state.pathParameters['dcrId']!);
              final agentName = state.extra as String? ?? '';
              return DcrExpensesPage(
                dcrSubmissionId: dcrId,
                agentName: agentName,
              );
            },
          ),
          GoRoute(
            name: 'teExpenses',
            path: '/expenses/te',
            builder: (context, state) => const TpExpensesPage(),
          ),
          GoRoute(
            name: 'addTpExpense',
            path: '/expenses/te/add',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final tourPlanId = extra['tourPlanId'] as int?;
              return AddTpExpensePage(tourPlanId: tourPlanId);
            },
          ),
          GoRoute(
            name: 'expenseApprovals',
            path: '/approvals/expenses',
            builder: (context, state) => const ExpenseApprovalsPage(),
          ),
          GoRoute(
            name: 'warehouses',
            path: '/admin/warehouses',
            builder: (context, state) => const WarehousesPage(),
          ),
          GoRoute(
            name: 'transportPartners',
            path: '/admin/transport-partners',
            builder: (context, state) => const TransportPartnersPage(),
          ),
          GoRoute(
            name: 'coreSourcingBloodBanks',
            path: '/admin/core-sourcing-blood-banks',
            builder: (context, state) => const CoreSourcingBloodBanksPage(),
          ),
          // ── Entity Management (Registration — Super Admin) ──────────────────
          GoRoute(
            name: 'entities',
            path: '/registration/entities',
            builder: (context, state) => const EntityListPage(),
          ),
          GoRoute(
            name: 'addEntity',
            path: '/registration/entities/add',
            builder: (context, state) => const EntityFormPage(),
          ),
          GoRoute(
            name: 'editEntity',
            path: '/registration/entities/edit/:entityId',
            builder: (context, state) {
              final entity = state.extra as EntityModel?;
              if (entity == null) return const EntityListPage();
              return EntityFormPage(editEntity: entity);
            },
          ),
          // ── User Management (Registration — Super Admin) ─────────────────────
          GoRoute(
            name: 'users',
            path: '/registration/users',
            builder: (context, state) => const UserListPage(),
          ),
          GoRoute(
            name: 'addUser',
            path: '/registration/users/add',
            builder: (context, state) => const UserFormPage(),
          ),
          GoRoute(
            name: 'editUser',
            path: '/registration/users/edit/:userId',
            builder: (context, state) {
              final user = state.extra as UserModel?;
              if (user == null) return const UserListPage();
              return UserFormPage(editUser: user);
            },
          ),
          // ── City Master (Registration — Super Admin) ──────────────────────────
          GoRoute(
            name: 'cities',
            path: '/master/cities',
            builder: (context, state) => const CityListPage(),
          ),
          GoRoute(
            name: 'addCity',
            path: '/master/cities/add',
            builder: (context, state) => const CityFormPage(),
          ),
          GoRoute(
            name: 'editCity',
            path: '/master/cities/edit/:cityId',
            builder: (context, state) {
              final city = state.extra as CityModel?;
              if (city == null) return const CityListPage();
              return CityFormPage(editCity: city);
            },
          ),
          // ── Entity Feature Settings (role 2) ─────────────────────────────────
          GoRoute(
            name: 'entityFeatureSettings',
            path: '/master/entity-features',
            builder: (context, state) => const EntityFeatureSettingsPage(),
          ),
          // ── User Report Mapping (role 2) ──────────────────────────────────────
          GoRoute(
            name: 'userReportMappings',
            path: '/master/user-report-mappings',
            builder: (context, state) => const UserReportMappingPage(),
          ),
          // ── Work Location Mapping (role 2) ────────────────────────────────────
          GoRoute(
            name: 'workLocationMappings',
            path: '/master/work-location-mappings',
            builder: (context, state) => const WorkLocationMappingPage(),
          ),
          // ── User KM Mapping (role 2) ──────────────────────────────────────────
          GoRoute(
            name: 'userKmMapping',
            path: '/master/km-mapping',
            builder: (context, state) => const UserKmMappingPage(),
          ),
          // ── Logistic Admin routes (role 7) ────────────────────────────────────
          GoRoute(
            name: 'laCollectionRequests',
            path: '/logistic/collection-requests',
            builder: (context, state) => const CollectionRequestsPage(),
          ),
          GoRoute(
            name: 'laManageCollections',
            path: '/logistic/manage-collections',
            builder: (context, state) => const ManageCollectionsPage(),
          ),
          GoRoute(
            name: 'laCollectionWarehouses',
            path: '/logistic/collection-warehouses',
            builder: (context, state) => const CollectionWarehousesPage(),
          ),
          GoRoute(
            name: 'laPlantWarehouses',
            path: '/logistic/plant-warehouses',
            builder: (context, state) => const PlantWarehousesPage(),
          ),
          // ── Warehouse Onboarding (role 2) ────────────────────────────────────
          GoRoute(
            name: 'onboardWarehouses',
            path: '/onboard/warehouses',
            builder: (context, state) => const WarehouseListPage(),
          ),
          GoRoute(
            name: 'addWarehouse',
            path: '/onboard/warehouses/add',
            builder: (context, state) => const WarehouseFormPage(),
          ),
          GoRoute(
            name: 'editWarehouse',
            path: '/onboard/warehouses/edit/:whId',
            builder: (context, state) {
              final wh = state.extra as WarehouseModel?;
              if (wh == null) return const WarehouseListPage();
              return WarehouseFormPage(editWarehouse: wh);
            },
          ),
          // ── Blood Bank Onboarding (role 2) ───────────────────────────────────
          GoRoute(
            name: 'bloodBanks',
            path: '/onboard/blood-banks',
            builder: (context, state) => const BloodBankListPage(),
          ),
          GoRoute(
            name: 'addBloodBank',
            path: '/onboard/blood-banks/add',
            builder: (context, state) => const BloodBankFormPage(),
          ),
          GoRoute(
            name: 'editBloodBank',
            path: '/onboard/blood-banks/edit/:bbId',
            builder: (context, state) {
              final bb = state.extra as BloodBankOnboardModel?;
              if (bb == null) return const BloodBankListPage();
              return BloodBankFormPage(editBloodBank: bb);
            },
          ),
          // ── Tour Planner sub-pages (role 2 — Company Admin) ──────────────────
          GoRoute(
            name: 'caTourCreate',
            path: '/onboard/tour-planner/create',
            builder: (context, state) => const TourPlannerPage(),
          ),
          GoRoute(
            name: 'caTourManage',
            path: '/onboard/tour-planner/manage',
            builder: (context, state) => const CaManageVisitsPage(),
          ),
          GoRoute(
            name: 'caTourDcr',
            path: '/onboard/tour-planner/dcr',
            builder: (context, state) => const DcrApprovalsPage(),
          ),
          GoRoute(
            name: 'caTourExpenses',
            path: '/onboard/tour-planner/expenses',
            builder: (context, state) => const CaExpensesClearancePage(),
          ),
          GoRoute(
            name: 'caTourCollection',
            path: '/onboard/tour-planner/collection',
            builder: (context, state) => const TpCollectionRequestsPage(),
          ),
          GoRoute(
            name: 'caTourPendingDcr',
            path: '/onboard/tour-planner/pending-dcr',
            builder: (context, state) => const PendingDcrSubmitPage(),
          ),
          GoRoute(
            name: 'caTourNonField',
            path: '/onboard/tour-planner/non-field',
            builder: (context, state) => const NonFieldWorkPage(),
          ),
          // ── T&E expense claim flow ────────────────────────────────────────────
          GoRoute(
            name: 'expenseDashboard',
            path: '/expense/dashboard',
            builder: (context, state) => const ExpenseDashboardScreen(),
          ),
          GoRoute(
            name: 'expenseNew',
            path: '/expense/new',
            builder: (context, state) => const DateZonePickerScreen(),
          ),
          GoRoute(
            name: 'expenseHq',
            path: '/expense/hq',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              final entitlement = extra?['entitlement'] as EntitlementModel?;
              final claimDate = extra?['claimDate'] as DateTime? ?? DateTime.now();
              if (entitlement == null) return const DateZonePickerScreen();
              return HQExpenseFormScreen(claimDate: claimDate, entitlement: entitlement);
            },
          ),
          GoRoute(
            name: 'expenseExhq',
            path: '/expense/exhq',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              final entitlement = extra?['entitlement'] as EntitlementModel?;
              final claimDate = extra?['claimDate'] as DateTime? ?? DateTime.now();
              if (entitlement == null) return const DateZonePickerScreen();
              return ExHQExpenseFormScreen(claimDate: claimDate, entitlement: entitlement);
            },
          ),
          GoRoute(
            name: 'expenseOutstation',
            path: '/expense/outstation',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>?;
              final entitlement = extra?['entitlement'] as EntitlementModel?;
              if (entitlement == null) return const DateZonePickerScreen();
              return OutstationExpenseFormScreen(entitlement: entitlement);
            },
          ),
          GoRoute(
            name: 'claimStatus',
            path: '/expense/:claimId/status',
            builder: (context, state) {
              final claimId = state.pathParameters['claimId'] ?? (state.extra as String? ?? '');
              return ClaimStatusScreen(claimId: claimId);
            },
          ),
          GoRoute(
            name: 'airTicketRequests',
            path: '/air-travel',
            builder: (context, state) => const AirTicketListPage(),
          ),
          GoRoute(
            name: 'addAirTicketRequest',
            path: '/air-travel/new',
            builder: (context, state) => const AirTicketRequestForm(),
          ),
          GoRoute(
            name: 'airTicketRequestDetail',
            path: '/air-travel/detail/:id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
              return AirTicketOrderDetailPage(requestId: id);
            },
          ),
          GoRoute(
            name: 'teamEngagementClaim',
            path: '/team-engagement/claim',
            builder: (context, state) => const TeamEngagementClaimScreen(),
          ),
          GoRoute(
            name: 'teamEngagement',
            path: '/team-engagement',
            builder: (context, state) => const TeamEngagementClaimScreen(),
          ),
          GoRoute(
            name: 'multiCity',
            path: '/expense/multi-city',
            builder: (context, state) => const MultiCityVehicleFormScreen(),
          ),
          // ── Approvals ─────────────────────────────────────────────────────────
          GoRoute(
            name: 'approvals',
            path: '/approvals',
            builder: (context, state) => const ManagerApprovalQueueScreen(),
          ),
          GoRoute(
            name: 'cooApprovals',
            path: '/approvals/coo',
            builder: (context, state) => const COOApprovalScreen(),
          ),
          // ── Settings ──────────────────────────────────────────────────────────
          GoRoute(
            name: 'settings',
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
          GoRoute(
            name: 'profile',
            path: '/profile',
            builder: (context, state) => const ProfilePage(),
          ),
          // ── Admin report placeholders ────────────────────────────────────────
          GoRoute(
            name: 'periodicWorkSummary',
            path: '/reports/periodic',
            builder: (context, state) => const PeriodicWorkSummaryPage(),
          ),
          GoRoute(
            name: 'bloodBanksReport',
            path: '/reports/blood-banks',
            builder: (context, state) => const BloodBanksReportPage(),
          ),
          GoRoute(
            name: 'userCollections',
            path: '/reports/user-collections',
            builder: (context, state) => const UserWiseCollectionSummaryPage(),
          ),
          GoRoute(
            name: 'bbCityCollections',
            path: '/reports/bb-city-collections',
            builder: (context, state) => const BloodBankCityCollectionsPage(),
          ),
          GoRoute(
            name: 'tourPlannerDatewise',
            path: '/reports/tour-planner',
            builder: (context, state) => const TourPlannerDatewiseSummaryPage(),
          ),
          GoRoute(
            name: 'userExpensesReport',
            path: '/reports/user-expenses',
            builder: (context, state) => const UserExpensesSummaryPage(),
          ),
          GoRoute(
            name: 'dcrSummary',
            path: '/reports/dcr-summary',
            builder: (context, state) => const DcrSummaryPage(),
          ),
          GoRoute(
            name: 'dcrWithExpenses',
            path: '/reports/dcr-expenses',
            builder: (context, state) => const DcrExpensesSummaryPage(),
          ),
          GoRoute(
            name: 'userLiveLocations',
            path: '/reports/live-locations',
            builder: (context, state) => const UserLiveLocationPage(),
          ),
          GoRoute(
            name: 'checkInCheckOut',
            path: '/reports/checkin',
            builder: (context, state) => const CheckInCheckOutSummaryPage(),
          ),
          // ── T&E Policy Configuration Engine ─────────────────────────────────────
          GoRoute(
            name: 'tePolicy',
            path: '/policy/te-config',
            builder: (context, state) => const TePolicyPage(),
          ),
          GoRoute(
            name: 'policyWizard',
            path: '/policy/wizard',
            builder: (context, state) => const PolicyConfigWizardPage(),
          ),
          GoRoute(
            name: 'allowanceMatrix',
            path: '/policy/wizard/step-5',
            builder: (context, state) {
              final wizardData = state.extra as PolicyWizardData?;
              return AllowanceRateMatrixScreen(wizardData: wizardData);
            },
          ),
          GoRoute(
            name: 'policyActive',
            path: '/policy/active',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              final version = extra['version'] as String? ?? '1';
              final effectiveDate = extra['effective_date'] as String? ?? '';
              return PolicyActiveScreen(version: version, effectiveDate: effectiveDate);
            },
          ),
        ], // ShellRoute routes
      ), // ShellRoute
    ],
  );

  static Future<String?> _authRedirect(BuildContext context, GoRouterState state) async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getString('pg_token') != null;
    final isGoingToLogin = state.uri.path == '/login';
    if (!isLoggedIn && !isGoingToLogin) return '/login';
    if (isLoggedIn && isGoingToLogin) return '/dashboard';
    return null;
  }
}

/// Shown when GoRouter cannot match a path.
class _NotFoundPage extends StatelessWidget {
  final String path;
  const _NotFoundPage({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 36, color: AppColors.primary),
              ),
              const SizedBox(height: 24),
              Text('Page Not Found', style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'The page "$path" could not be found.',
                style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              GestureDetector(
                onTap: () => context.goNamed('dashboard'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Back to Dashboard',
                    style: AppTypography.subheadline
                        .copyWith(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
