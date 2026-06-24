import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_service.dart';
import 'glass_card.dart';

/// Modern sidebar with pill-shaped active highlight, hover effects, and smooth animations.
/// Used as a fixed left panel on web/tablet and as Drawer content on mobile.
class FuturisticSidebar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTap;
  final VoidCallback? onClose;
  final int roleId;

  const FuturisticSidebar({
    super.key,
    required this.selectedIndex,
    required this.onItemTap,
    required this.roleId,
    this.onClose,
  });

  @override
  State<FuturisticSidebar> createState() => _FuturisticSidebarState();
}

class _FuturisticSidebarState extends State<FuturisticSidebar> {
  final Set<String> _expandedGroups = {};

  void _toggleGroup(String label) =>
      setState(() => _expandedGroups.contains(label) ? _expandedGroups.remove(label) : _expandedGroups.add(label));

  Future<void> _confirmLogout() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ApiService.clearToken();
      if (mounted) context.go('/login');
    }
  }

  static const _managerRoles = [1, 2, 3, 6, 18, 19];

  static List<_SidebarItem> _adminItems(
    String groupLabel, {
    bool showEntity = true,
    bool showBloodBank = false,
    bool showWarehouse = false,
    bool showTourPlanner = false,
    bool showEntityFeature = false,
    bool showUserReportMapping = false,
    bool showWorkLocationMapping = false,
    bool showKmMapping = false,
  }) =>
      [
        const _SidebarItem(
            icon: CupertinoIcons.house_fill, label: 'Dashboard', routeName: 'dashboard', pathPrefix: '/dashboard'),
        _SidebarItem(
          icon: CupertinoIcons.person_badge_plus_fill,
          label: groupLabel,
          children: [
            if (showEntity)
              const _SidebarChildItem(
                icon: CupertinoIcons.building_2_fill,
                label: 'Entity',
                routeName: 'entities',
                pathPrefix: '/registration/entities',
              ),
            const _SidebarChildItem(
              icon: CupertinoIcons.person_2_fill,
              label: 'User',
              routeName: 'users',
              pathPrefix: '/registration/users',
            ),
            if (showBloodBank)
              const _SidebarChildItem(
                icon: CupertinoIcons.drop_fill,
                label: 'Blood Bank',
                routeName: 'bloodBanks',
                pathPrefix: '/onboard/blood-banks',
              ),
            if (showWarehouse)
              const _SidebarChildItem(
                icon: CupertinoIcons.building_2_fill,
                label: 'Warehouse',
                routeName: 'onboardWarehouses',
                pathPrefix: '/onboard/warehouses',
              ),
          ],
        ),
        if (showTourPlanner)
          const _SidebarItem(
            icon: CupertinoIcons.map_fill,
            label: 'Tour Planner',
            children: [
              _SidebarChildItem(
                icon: CupertinoIcons.calendar_badge_plus,
                label: 'Create Tour Planner',
                routeName: 'caTourCreate',
                pathPrefix: '/onboard/tour-planner/create',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.list_bullet,
                label: 'Manage Tour Planner',
                routeName: 'caTourManage',
                pathPrefix: '/onboard/tour-planner/manage',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.checkmark_seal_fill,
                label: 'DCR Approvals',
                routeName: 'caTourDcr',
                pathPrefix: '/onboard/tour-planner/dcr',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.creditcard_fill,
                label: 'Expense Approvals',
                routeName: 'expenseApprovals',
                pathPrefix: '/approvals/expenses',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.bag_fill,
                label: 'TP Collection Requests',
                routeName: 'caTourCollection',
                pathPrefix: '/onboard/tour-planner/collection',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.clock_fill,
                label: 'Pending DCR Submit',
                routeName: 'caTourPendingDcr',
                pathPrefix: '/onboard/tour-planner/pending-dcr',
              ),
              _SidebarChildItem(
                icon: CupertinoIcons.briefcase_fill,
                label: 'Non-Field Work',
                routeName: 'caTourNonField',
                pathPrefix: '/onboard/tour-planner/non-field',
              ),
            ],
          ),
        const _SidebarItem(label: 'Reports', isSection: true),
        const _SidebarItem(
            icon: CupertinoIcons.chart_bar_square_fill,
            label: 'Periodic Work Summary',
            routeName: 'periodicWorkSummary',
            pathPrefix: '/reports/periodic'),
        const _SidebarItem(
            icon: CupertinoIcons.drop_fill,
            label: 'Blood Banks',
            routeName: 'bloodBanksReport',
            pathPrefix: '/reports/blood-banks'),
        const _SidebarItem(
            icon: CupertinoIcons.bag_fill,
            label: 'User Collections',
            routeName: 'userCollections',
            pathPrefix: '/reports/user-collections'),
        const _SidebarItem(
            icon: CupertinoIcons.building_2_fill,
            label: 'BB / City Collections',
            routeName: 'bbCityCollections',
            pathPrefix: '/reports/bb-city-collections'),
        const _SidebarItem(
            icon: CupertinoIcons.calendar,
            label: 'Tour Planner Datewise',
            routeName: 'tourPlannerDatewise',
            pathPrefix: '/reports/tour-planner'),
        const _SidebarItem(
            icon: CupertinoIcons.creditcard_fill,
            label: 'User Expenses',
            routeName: 'userExpensesReport',
            pathPrefix: '/reports/user-expenses'),
        const _SidebarItem(
            icon: CupertinoIcons.doc_text_fill,
            label: 'DCR Summary',
            routeName: 'dcrSummary',
            pathPrefix: '/reports/dcr-summary'),
        const _SidebarItem(
            icon: CupertinoIcons.money_dollar_circle_fill,
            label: 'DCR with Expenses',
            routeName: 'dcrWithExpenses',
            pathPrefix: '/reports/dcr-expenses'),
        const _SidebarItem(
            icon: CupertinoIcons.location_fill,
            label: 'User Live Locations',
            routeName: 'userLiveLocations',
            pathPrefix: '/reports/live-locations'),
        const _SidebarItem(
            icon: CupertinoIcons.checkmark_circle_fill,
            label: 'Check In-Check Out',
            routeName: 'checkInCheckOut',
            pathPrefix: '/reports/checkin'),
        const _SidebarItem(label: 'Settings', isSection: true),
        const _SidebarItem(
            icon: CupertinoIcons.map_fill, label: 'City Master', routeName: 'cities', pathPrefix: '/master/cities'),
        if (showEntityFeature)
          const _SidebarItem(
              icon: CupertinoIcons.slider_horizontal_3,
              label: 'Entity Features',
              routeName: 'entityFeatureSettings',
              pathPrefix: '/master/entity-features'),
        if (showUserReportMapping)
          const _SidebarItem(
              icon: CupertinoIcons.person_2_fill,
              label: 'User Report Mapping',
              routeName: 'userReportMappings',
              pathPrefix: '/master/user-report-mappings'),
        if (showWorkLocationMapping)
          const _SidebarItem(
              icon: CupertinoIcons.map_pin_ellipse,
              label: 'Work Location Mapping',
              routeName: 'workLocationMappings',
              pathPrefix: '/master/work-location-mappings'),
        if (showKmMapping)
          const _SidebarItem(
              icon: CupertinoIcons.speedometer,
              label: 'KM Mapping',
              routeName: 'userKmMapping',
              pathPrefix: '/master/km-mapping'),
        const _SidebarItem(
            icon: CupertinoIcons.doc_text_fill,
            label: 'T&E Policy',
            routeName: 'tePolicy',
            pathPrefix: '/policy/te-config'),
        const _SidebarItem(
            icon: CupertinoIcons.airplane,
            label: 'Air Travel Requests',
            routeName: 'airTicketRequests',
            pathPrefix: '/air-travel'),
        const _SidebarItem(
            icon: CupertinoIcons.person_fill, label: 'Profile', routeName: 'profile', pathPrefix: '/profile'),
      ];

  List<_SidebarItem> get _items {
    if (widget.roleId == 1) return _adminItems('Registration');
    if (widget.roleId == 2) {
      return _adminItems('On Board',
          showEntity: false,
          showBloodBank: true,
          showWarehouse: true,
          showTourPlanner: true,
          showEntityFeature: true,
          showUserReportMapping: true,
          showWorkLocationMapping: true,
          showKmMapping: true);
    }
    if (widget.roleId == 6) {
      // Role 6 (RBE) now acts as manager for expenses/DCRs
      return _adminItems('Team Management',
          showEntity: false,
          showBloodBank: false,
          showWarehouse: false,
          showTourPlanner: true,
          showEntityFeature: false,
          showUserReportMapping: false,
          showWorkLocationMapping: false,
          showKmMapping: false);
    }
    if (widget.roleId == 7) {
      return [
        const _SidebarItem(
            icon: CupertinoIcons.square_grid_2x2_fill,
            label: 'Dashboard',
            routeName: 'dashboard',
            pathPrefix: '/dashboard'),
        const _SidebarItem(
          icon: CupertinoIcons.doc_text_fill,
          label: 'TP Collections',
          children: [
            _SidebarChildItem(
              icon: CupertinoIcons.doc_on_clipboard,
              label: 'Collection Requests',
              routeName: 'laCollectionRequests',
              pathPrefix: '/logistic/collection-requests',
            ),
            _SidebarChildItem(
              icon: CupertinoIcons.list_bullet,
              label: 'Manage Collections',
              routeName: 'laManageCollections',
              pathPrefix: '/logistic/manage-collections',
            ),
          ],
        ),
        const _SidebarItem(label: 'Reports', isSection: true),
        const _SidebarItem(
            icon: CupertinoIcons.building_2_fill,
            label: 'Collection Warehouses',
            routeName: 'laCollectionWarehouses',
            pathPrefix: '/logistic/collection-warehouses'),
        const _SidebarItem(
            icon: CupertinoIcons.chart_bar_square_fill,
            label: 'Plant Warehouses',
            routeName: 'laPlantWarehouses',
            pathPrefix: '/logistic/plant-warehouses'),
        const _SidebarItem(label: 'Settings', isSection: true),
        const _SidebarItem(
            icon: CupertinoIcons.person_fill, label: 'Profile', routeName: 'profile', pathPrefix: '/profile'),
      ];
    }
    final isField = !_managerRoles.contains(widget.roleId);
    final isSourcingAgent = widget.roleId == 8;
    return [
      const _SidebarItem(
          icon: CupertinoIcons.house_fill, label: 'Dashboard', routeName: 'dashboard', pathPrefix: '/dashboard'),
      const _SidebarItem(
          icon: CupertinoIcons.map_fill, label: 'Tour Plans', routeName: 'tourPlan', pathPrefix: '/tour-plan'),
      if (isSourcingAgent)
        const _SidebarItem(
          icon: CupertinoIcons.calendar_badge_plus,
          label: 'Create Tour Plan',
          routeName: 'tourPlan',
          pathPrefix: '/tour-plan',
        ),
      const _SidebarItem(
          icon: CupertinoIcons.location_fill, label: 'Visits', routeName: 'manageVisits', pathPrefix: '/visits/manage'),
      if (isField)
        const _SidebarItem(
            icon: CupertinoIcons.doc_text_fill,
            label: 'Report Visits',
            routeName: 'reportVisits',
            pathPrefix: '/visits/report'),
      const _SidebarItem(
          icon: CupertinoIcons.creditcard_fill, label: 'Expenses', routeName: 'expenses', pathPrefix: '/expenses'),
      const _SidebarItem(
          icon: CupertinoIcons.checkmark_shield_fill,
          label: 'DCR Approvals',
          routeName: 'dcrApprovals',
          pathPrefix: '/dcr'),
      const _SidebarItem(
          icon: CupertinoIcons.briefcase_fill, label: 'T & E', routeName: 'teExpenses', pathPrefix: '/expenses/te'),
      const _SidebarItem(
          icon: CupertinoIcons.airplane,
          label: 'Air Travel',
          routeName: 'airTicketRequests',
          pathPrefix: '/air-travel'),
      const _SidebarItem(
          icon: CupertinoIcons.person_fill, label: 'Profile', routeName: 'profile', pathPrefix: '/profile'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 0,
      blur: 0,
      color: const Color(0xFF1560BD),
      border: Border.all(color: const Color(0xFF1560BD), width: 0),
      shadows: [
        BoxShadow(
          color: const Color(0xFF1560BD).withOpacity(0.30),
          blurRadius: 28,
          offset: const Offset(6, 0),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Logo ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      CupertinoIcons.drop_fill,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'PlasmaGen',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.onClose != null)
                    GestureDetector(
                      onTap: widget.onClose,
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        color: Colors.white.withOpacity(0.45),
                        size: 22,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 8),
            Divider(color: Colors.white.withOpacity(0.15), height: 24, thickness: 0.5),

            // ── Nav items ─────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(_items.length, (i) {
                    final item = _items[i];
                    if (item.isSection) {
                      return _SectionLabel(label: item.label);
                    }
                    if (item.isGroup) {
                      return _ExpandableNavItem(
                        item: item,
                        isExpanded: _expandedGroups.contains(item.label),
                        onToggle: () => _toggleGroup(item.label),
                      );
                    }
                    if (item.isRoutable) {
                      final currentPath = GoRouterState.of(context).uri.path;
                      return _NavItem(
                        item: item,
                        isActive: item.pathPrefix.isNotEmpty ? currentPath.startsWith(item.pathPrefix) : false,
                        onTap: () => context.goNamed(item.routeName),
                      );
                    }
                    return _NavItem(
                      item: item,
                      isActive: i == widget.selectedIndex,
                      onTap: () => widget.onItemTap(i),
                    );
                  }),
                ),
              ),
            ),

            // ── Footer / Logout ────────────────────────────────────────
            Divider(color: Colors.white.withOpacity(0.15), height: 24, thickness: 0.5),
            _NavItem(
              item: const _SidebarItem(icon: CupertinoIcons.power, label: 'Sign Out'),
              isActive: false,
              isLogout: true,
              onTap: _confirmLogout,
            ),
          ],
        ),
      ),
    );
  }
}

// ── _SectionLabel ─────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: Colors.white.withOpacity(0.40),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

// ── _NavItem ──────────────────────────────────────────────────────────────────
class _NavItem extends StatefulWidget {
  final _SidebarItem item;
  final bool isActive;
  final bool isLogout;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.isActive,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bool isActive = widget.isActive;

    // Float right: more left margin than right when active
    final EdgeInsets outerMargin = isActive
        ? const EdgeInsets.only(left: 14, right: 4, top: 4, bottom: 4)
        : _hovered
            ? const EdgeInsets.only(left: 8, right: 4, top: 3, bottom: 3)
            : const EdgeInsets.symmetric(vertical: 2);

    final Color bgColor = isActive
        ? Colors.white
        : _hovered
            ? Colors.white.withOpacity(0.12)
            : Colors.transparent;

    final Color itemColor = widget.isLogout
        ? Colors.white
        : isActive
            ? const Color(0xFF1A3A6B)
            : Colors.white.withOpacity(0.95);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          margin: outerMargin,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(26),
            boxShadow: isActive
                ? [
                    // Darker blue hard shadow — "darker color below" depth layer
                    BoxShadow(
                      color: const Color(0xFF0D4A96).withOpacity(0.85),
                      blurRadius: 0,
                      spreadRadius: 0,
                      offset: const Offset(3, 4),
                    ),
                    // Soft ambient shadow
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(widget.item.icon!, size: 18, color: itemColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.item.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: itemColor,
                    letterSpacing: 0.1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── _ExpandableNavItem ────────────────────────────────────────────────────────
class _ExpandableNavItem extends StatefulWidget {
  final _SidebarItem item;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _ExpandableNavItem({
    required this.item,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  State<_ExpandableNavItem> createState() => _ExpandableNavItemState();
}

class _ExpandableNavItemState extends State<_ExpandableNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bool isExpanded = widget.isExpanded;

    final EdgeInsets outerMargin = isExpanded
        ? const EdgeInsets.only(left: 14, right: 4, top: 4, bottom: 4)
        : _hovered
            ? const EdgeInsets.only(left: 8, right: 4, top: 3, bottom: 3)
            : const EdgeInsets.symmetric(vertical: 2);

    final Color bgColor = isExpanded
        ? Colors.white
        : _hovered
            ? Colors.white.withOpacity(0.12)
            : Colors.transparent;

    final Color itemColor = isExpanded ? const Color(0xFF1A3A6B) : Colors.white.withOpacity(0.95);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Parent row ────────────────────────────────────────────────
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              margin: outerMargin,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(26),
                boxShadow: isExpanded
                    ? [
                        BoxShadow(
                          color: const Color(0xFF0D4A96).withOpacity(0.85),
                          blurRadius: 0,
                          spreadRadius: 0,
                          offset: const Offset(3, 4),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Icon(widget.item.icon!, size: 18, color: itemColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isExpanded ? FontWeight.w600 : FontWeight.w500,
                        color: itemColor,
                        letterSpacing: 0.1,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 12,
                      color: isExpanded ? const Color(0xFF1A1A1A).withOpacity(0.50) : Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Children (animated expand/collapse) ───────────────────────
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 250),
          crossFadeState: widget.isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 4),
            child: Column(
              children: widget.item.children.map((child) => _ChildNavItem(child: child)).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// ── _ChildNavItem ─────────────────────────────────────────────────────────────
class _ChildNavItem extends StatefulWidget {
  final _SidebarChildItem child;
  const _ChildNavItem({required this.child});

  @override
  State<_ChildNavItem> createState() => _ChildNavItemState();
}

class _ChildNavItemState extends State<_ChildNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final EdgeInsets outerMargin = _hovered
        ? const EdgeInsets.only(left: 6, right: 4, top: 2, bottom: 2)
        : const EdgeInsets.symmetric(vertical: 2);

    final Color bgColor = _hovered ? Colors.white.withOpacity(0.12) : Colors.transparent;

    final itemColor = Colors.white.withOpacity(0.92);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.goNamed(widget.child.routeName),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          margin: outerMargin,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.60),
                  shape: BoxShape.circle,
                ),
              ),
              Icon(widget.child.icon, size: 15, color: itemColor),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.child.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: itemColor,
                    letterSpacing: 0.1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── _SidebarItem ──────────────────────────────────────────────────────────────
class _SidebarItem {
  final IconData? icon;
  final String label;
  final bool isSection;
  final List<_SidebarChildItem> children;
  final String routeName;
  final String pathPrefix;

  const _SidebarItem({
    this.icon,
    required this.label,
    this.isSection = false,
    this.children = const [],
    this.routeName = '',
    this.pathPrefix = '',
  });

  bool get isGroup => children.isNotEmpty;
  bool get isRoutable => routeName.isNotEmpty;
}

// ── _SidebarChildItem ─────────────────────────────────────────────────────────
class _SidebarChildItem {
  final IconData icon;
  final String label;
  final String routeName;
  final String pathPrefix;

  const _SidebarChildItem({
    required this.icon,
    required this.label,
    required this.routeName,
    this.pathPrefix = '',
  });
}
