import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/apple_sidebar.dart';

/// Web sidebar — thin wrapper over AppleSidebar with PlasmaGen nav items.
class DashboardSidebarWeb extends StatelessWidget {
  final String userName;
  final String? profilePicUrl;
  final int roleId;

  const DashboardSidebarWeb({
    super.key,
    required this.userName,
    required this.profilePicUrl,
    this.roleId = 1,
  });

  static List<SidebarItem> _buildItems(String groupLabel, {bool showEntity = true, bool showBloodBank = false, bool showWarehouse = false, bool showTourPlanner = false, bool showEntityFeature = false, bool showUserReportMapping = false, bool showWorkLocationMapping = false, bool showKmMapping = false}) => [
    const SidebarItem(
      label: 'Dashboard',
      icon: CupertinoIcons.house,
      activeIcon: CupertinoIcons.house_fill,
      routeName: 'dashboard',
      pathPrefix: '/dashboard',
    ),
    // ── Registration / On Board (expandable group) ───────────────────────────
    SidebarItem(
      label: groupLabel,
      icon: CupertinoIcons.person_badge_plus,
      activeIcon: CupertinoIcons.person_badge_plus,
      children: [
        if (showEntity)
          const SidebarItem(
            label: 'Entity',
            icon: CupertinoIcons.building_2_fill,
            activeIcon: CupertinoIcons.building_2_fill,
            routeName: 'entities',
            pathPrefix: '/registration/entities',
          ),
        const SidebarItem(
          label: 'User',
          icon: CupertinoIcons.person_2_fill,
          activeIcon: CupertinoIcons.person_2_fill,
          routeName: 'users',
          pathPrefix: '/registration/users',
        ),
        if (showBloodBank)
          const SidebarItem(
            label:      'Blood Bank',
            icon:       CupertinoIcons.drop_fill,
            activeIcon: CupertinoIcons.drop_fill,
            routeName:  'bloodBanks',
            pathPrefix: '/onboard/blood-banks',
          ),
        if (showWarehouse)
          const SidebarItem(
            label:      'Warehouse',
            icon:       CupertinoIcons.building_2_fill,
            activeIcon: CupertinoIcons.building_2_fill,
            routeName:  'onboardWarehouses',
            pathPrefix: '/onboard/warehouses',
          ),
      ],
    ),
    if (showTourPlanner)
      const SidebarItem(
        label:      'Tour Planner',
        icon:       CupertinoIcons.map_fill,
        activeIcon: CupertinoIcons.map_fill,
        children: [
          SidebarItem(
            label:      'Create Tour Planner',
            icon:       CupertinoIcons.calendar_badge_plus,
            activeIcon: CupertinoIcons.calendar_badge_plus,
            routeName:  'caTourCreate',
            pathPrefix: '/onboard/tour-planner/create',
          ),
          SidebarItem(
            label:      'Manage Tour Planner',
            icon:       CupertinoIcons.list_bullet,
            activeIcon: CupertinoIcons.list_bullet,
            routeName:  'caTourManage',
            pathPrefix: '/onboard/tour-planner/manage',
          ),
          SidebarItem(
            label:      'DCR Approvals',
            icon:       CupertinoIcons.checkmark_seal_fill,
            activeIcon: CupertinoIcons.checkmark_seal_fill,
            routeName:  'caTourDcr',
            pathPrefix: '/onboard/tour-planner/dcr',
          ),
          SidebarItem(
            label:      'Expense Clearance',
            icon:       CupertinoIcons.creditcard_fill,
            activeIcon: CupertinoIcons.creditcard_fill,
            routeName:  'caTourExpenses',
            pathPrefix: '/onboard/tour-planner/expenses',
          ),
          SidebarItem(
            label:      'TP Collection Requests',
            icon:       CupertinoIcons.bag_fill,
            activeIcon: CupertinoIcons.bag_fill,
            routeName:  'caTourCollection',
            pathPrefix: '/onboard/tour-planner/collection',
          ),
          SidebarItem(
            label:      'Pending DCR Submit',
            icon:       CupertinoIcons.clock_fill,
            activeIcon: CupertinoIcons.clock_fill,
            routeName:  'caTourPendingDcr',
            pathPrefix: '/onboard/tour-planner/pending-dcr',
          ),
          SidebarItem(
            label:      'Non-Field Work',
            icon:       CupertinoIcons.briefcase_fill,
            activeIcon: CupertinoIcons.briefcase_fill,
            routeName:  'caTourNonField',
            pathPrefix: '/onboard/tour-planner/non-field',
          ),
        ],
      ),
    SidebarItem(
      label: 'Tour Plan',
      icon: CupertinoIcons.map,
      activeIcon: CupertinoIcons.map_fill,
      routeName: 'tourPlan',
      pathPrefix: '/tour-plan',
    ),
    SidebarItem(
      label: 'Visits',
      icon: CupertinoIcons.location,
      activeIcon: CupertinoIcons.location_fill,
      routeName: 'manageVisits',
      pathPrefix: '/visits',
    ),
    SidebarItem(
      label: 'Expenses',
      icon: CupertinoIcons.creditcard,
      activeIcon: CupertinoIcons.creditcard_fill,
      routeName: 'expenses',
      pathPrefix: '/expenses',
    ),
    SidebarItem(
      label: 'DCR Approvals',
      icon: CupertinoIcons.checkmark_seal,
      activeIcon: CupertinoIcons.checkmark_seal_fill,
      routeName: 'dcrApprovals',
      pathPrefix: '/dcr',
    ),
    SidebarItem(
      label: 'T&E',
      icon: CupertinoIcons.briefcase,
      activeIcon: CupertinoIcons.briefcase_fill,
      routeName: 'teExpenses',
      pathPrefix: '/expenses/te',
    ),
    SidebarItem(
      label: 'City Master',
      icon: CupertinoIcons.map_fill,
      activeIcon: CupertinoIcons.map_fill,
      routeName: 'cities',
      pathPrefix: '/master/cities',
    ),
    if (showEntityFeature)
      const SidebarItem(
        label:      'Entity Features',
        icon:       CupertinoIcons.slider_horizontal_3,
        activeIcon: CupertinoIcons.slider_horizontal_3,
        routeName:  'entityFeatureSettings',
        pathPrefix: '/master/entity-features',
      ),
    if (showUserReportMapping)
      const SidebarItem(
        label:      'User Report Mapping',
        icon:       CupertinoIcons.person_2_fill,
        activeIcon: CupertinoIcons.person_2_fill,
        routeName:  'userReportMappings',
        pathPrefix: '/master/user-report-mappings',
      ),
    if (showWorkLocationMapping)
      const SidebarItem(
        label:      'Work Location Mapping',
        icon:       CupertinoIcons.map_pin_ellipse,
        activeIcon: CupertinoIcons.map_pin_ellipse,
        routeName:  'workLocationMappings',
        pathPrefix: '/master/work-location-mappings',
      ),
    if (showKmMapping)
      const SidebarItem(
        label:      'KM Mapping',
        icon:       CupertinoIcons.speedometer,
        activeIcon: CupertinoIcons.speedometer,
        routeName:  'userKmMapping',
        pathPrefix: '/master/km-mapping',
      ),
    const SidebarItem(
      label:      'T&E Policy',
      icon:       CupertinoIcons.doc_text,
      activeIcon: CupertinoIcons.doc_text_fill,
      routeName:  'tePolicy',
      pathPrefix: '/policy/te-config',
    ),
    const SidebarItem(
      label: 'Profile',
      icon: CupertinoIcons.person,
      activeIcon: CupertinoIcons.person_fill,
      routeName: 'profile',
      pathPrefix: '/profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouterState.of(context).uri.path;
    return AppleSidebar(
      userName: userName,
      profilePicUrl: profilePicUrl,
      items: _buildItems(
        roleId == 2 ? 'On Board' : 'Registration',
        showEntity:           roleId != 2,
        showBloodBank:        roleId == 2,
        showWarehouse:        roleId == 2,
        showTourPlanner:      roleId == 2,
        showEntityFeature:       roleId == 2,
        showUserReportMapping:   roleId == 2,
        showWorkLocationMapping: roleId == 2,
        showKmMapping:           roleId == 2,
      ),
      currentPath: currentPath,
    );
  }
}
