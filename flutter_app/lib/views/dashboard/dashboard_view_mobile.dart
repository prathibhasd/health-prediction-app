import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'widgets/modern_widgets.dart';
import '../../pages/dashboard/sub_menu_screen.dart';

class DashboardViewMobile extends StatefulWidget {
  final int roleId;
  final String userName;
  final String? profilePicUrl;
  final bool isLoadingStats;
  final String? statsError;
  final int bloodBanksCount;
  final int warehousesCount;
  final int agentsCount;
  final int sourcingVisitsCount;
  final int collectionVisitsCount;
  final double sourcingTrendPercent;
  final double collectionTrendPercent;
  final double totalVisitsTrendPercent;
  final bool isCheckedIn;
  final bool isCheckingInOut;
  final DateTime? checkInTime;
  final bool isNonFieldWork;
  final bool isSavingNonFieldWork;
  final VoidCallback onRefresh;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;
  final VoidCallback onNonFieldWorkPressed;
  final VoidCallback onRetryStats;

  const DashboardViewMobile({
    super.key,
    required this.roleId,
    required this.userName,
    required this.profilePicUrl,
    required this.isLoadingStats,
    required this.statsError,
    required this.bloodBanksCount,
    required this.warehousesCount,
    required this.agentsCount,
    required this.sourcingVisitsCount,
    required this.collectionVisitsCount,
    required this.sourcingTrendPercent,
    required this.collectionTrendPercent,
    required this.totalVisitsTrendPercent,
    required this.isCheckedIn,
    required this.isCheckingInOut,
    required this.checkInTime,
    required this.isNonFieldWork,
    required this.isSavingNonFieldWork,
    required this.onRefresh,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onNonFieldWorkPressed,
    required this.onRetryStats,
  });

  @override
  State<DashboardViewMobile> createState() => _DashboardViewMobileState();
}

class _DashboardViewMobileState extends State<DashboardViewMobile> {
  static const _managerRoles = [1, 2, 3, 6, 18, 19];
  bool get _isFieldUser => !_managerRoles.contains(widget.roleId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF3B82F6),
          onRefresh: () async => widget.onRefresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Premium Top Section ─────────────────────────────
                PremiumHeaderCard(
                  userName: widget.userName,
                  designation: widget.roleId == 1 ? 'Administrator' : 'Field Professional',
                  profilePicUrl: widget.profilePicUrl,
                  primaryButtonLabel: widget.isCheckedIn ? 'Check Out' : 'Check In',
                  onPrimaryAction: widget.isCheckedIn ? widget.onCheckOut : widget.onCheckIn,
                  secondaryButtonLabel: 'Non-Field Work',
                  onSecondaryAction: widget.onNonFieldWorkPressed,
                  isPrimaryLoading: widget.isCheckingInOut,
                  isSecondaryLoading: widget.isSavingNonFieldWork,
                  // New stats integration
                  totalVisits: '${widget.sourcingVisitsCount + widget.collectionVisitsCount}',
                  bloodBanks: '${widget.bloodBanksCount}',
                  collection: '${widget.collectionVisitsCount}',
                  agents: '${widget.agentsCount}',
                  isLoadingStats: widget.isLoadingStats,
                ),
                const SizedBox(height: 32),

                // ── QUICK ACTIONS GRID ──────────────────────────────
                const _SectionTitle(title: 'Quick Actions'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                    children: _buildMenuItems(),
                  ),
                ),
                const SizedBox(height: 32),

                // ── ANALYTICS CARDS (KPIs) ──────────────────────────
                const _SectionTitle(title: 'Overview Analytics'),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    ModernStatCard(
                      label: 'Total Visits',
                      value: '${widget.sourcingVisitsCount + widget.collectionVisitsCount}',
                      icon: CupertinoIcons.location_fill,
                      iconBgColor: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF3B82F6),
                      trend:
                          '${widget.totalVisitsTrendPercent > 0 ? '+' : ''}${widget.totalVisitsTrendPercent.toStringAsFixed(1)}%',
                      isLoading: widget.isLoadingStats,
                    ),
                    ModernStatCard(
                      label: 'Blood Banks',
                      value: '${widget.bloodBanksCount}',
                      icon: CupertinoIcons.drop_fill,
                      iconBgColor: const Color(0xFFFEF2F2),
                      iconColor: const Color(0xFFEF4444),
                      trend: '+${widget.bloodBanksCount}',
                      isLoading: widget.isLoadingStats,
                    ),
                    ModernStatCard(
                      label: 'Collection',
                      value: '${widget.collectionVisitsCount}',
                      icon: CupertinoIcons.bag_fill,
                      iconBgColor: const Color(0xFFF0FDF4),
                      iconColor: const Color(0xFF22C55E),
                      trend:
                          '${widget.collectionTrendPercent > 0 ? '+' : ''}${widget.collectionTrendPercent.toStringAsFixed(1)}%',
                      isLoading: widget.isLoadingStats,
                    ),
                    ModernStatCard(
                      label: 'Agents',
                      value: '${widget.agentsCount}',
                      icon: CupertinoIcons.person_2_fill,
                      iconBgColor: const Color(0xFFFAF5FF),
                      iconColor: const Color(0xFFA855F7),
                      trend: '+${widget.agentsCount}',
                      isLoading: widget.isLoadingStats,
                    ),
                  ],
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMenuItems() {
    // Role 1 & 2: Admin/Manager
    if ([1, 2].contains(widget.roleId)) {
      return [
        MenuCard(
          label: 'On Boarding',
          icon: CupertinoIcons.building_2_fill,
          iconColor: const Color(0xFF3B82F6),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'On Boarding',
            'items': [
              SubMenuItem(
                  label: 'Entities',
                  icon: CupertinoIcons.building_2_fill,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'entities'),
              SubMenuItem(
                  label: 'Blood Banks',
                  icon: CupertinoIcons.drop_fill,
                  iconColor: const Color(0xFFEF4444),
                  routeName: 'bloodBanks'),
              SubMenuItem(
                  label: 'Warehouses',
                  icon: CupertinoIcons.cube_box_fill,
                  iconColor: const Color(0xFF8B5CF6),
                  routeName: 'onboardWarehouses'),
            ],
          }),
        ),
        MenuCard(
          label: 'Tour Planner',
          icon: CupertinoIcons.map_fill,
          iconColor: const Color(0xFFF59E0B),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'Tour Planner',
            'items': [
              SubMenuItem(
                  label: 'Manage TP',
                  icon: CupertinoIcons.list_bullet,
                  iconColor: const Color(0xFFF59E0B),
                  routeName: 'caTourManage'),
              SubMenuItem(
                  label: 'DCR Apprv',
                  icon: CupertinoIcons.checkmark_shield_fill,
                  iconColor: const Color(0xFF10B981),
                  routeName: 'caTourDcr'),
              SubMenuItem(
                  label: 'Exp Apprv',
                  icon: CupertinoIcons.creditcard_fill,
                  iconColor: const Color(0xFF06B6D4),
                  routeName: 'expenseApprovals'),
              SubMenuItem(
                  label: 'Collections',
                  icon: CupertinoIcons.bag_fill,
                  iconColor: const Color(0xFF8B5CF6),
                  routeName: 'caTourCollection'),
              SubMenuItem(
                  label: 'Pending DCR',
                  icon: CupertinoIcons.clock_fill,
                  iconColor: const Color(0xFFEF4444),
                  routeName: 'caTourPendingDcr'),
              SubMenuItem(
                  label: 'Non-Field',
                  icon: CupertinoIcons.briefcase_fill,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'caTourNonField'),
            ],
          }),
        ),
        MenuCard(
          label: 'Reports',
          icon: CupertinoIcons.chart_bar_square_fill,
          iconColor: const Color(0xFF10B981),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'Reports',
            'items': [
              SubMenuItem(
                  label: 'Work Summary',
                  icon: CupertinoIcons.chart_bar_square_fill,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'periodicWorkSummary'),
              SubMenuItem(
                  label: 'Blood Banks',
                  icon: CupertinoIcons.drop_fill,
                  iconColor: const Color(0xFFEF4444),
                  routeName: 'bloodBanksReport'),
              SubMenuItem(
                  label: 'Collections',
                  icon: CupertinoIcons.bag_fill,
                  iconColor: const Color(0xFF10B981),
                  routeName: 'userCollections'),
              SubMenuItem(
                  label: 'BB/City Coll',
                  icon: CupertinoIcons.building_2_fill,
                  iconColor: const Color(0xFFF59E0B),
                  routeName: 'bbCityCollections'),
              SubMenuItem(
                  label: 'Datewise TP',
                  icon: CupertinoIcons.calendar,
                  iconColor: const Color(0xFF8B5CF6),
                  routeName: 'tourPlannerDatewise'),
              SubMenuItem(
                  label: 'Live Locs',
                  icon: CupertinoIcons.location_fill,
                  iconColor: const Color(0xFFEF4444),
                  routeName: 'userLiveLocations'),
              SubMenuItem(
                  label: 'Checkins',
                  icon: CupertinoIcons.checkmark_circle_fill,
                  iconColor: const Color(0xFF22C55E),
                  routeName: 'checkInCheckOut'),
            ],
          }),
        ),
        MenuCard(
          label: 'Settings',
          icon: CupertinoIcons.slider_horizontal_3,
          iconColor: const Color(0xFF8B5CF6),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'Master Settings',
            'items': [
              SubMenuItem(
                  label: 'City Master',
                  icon: CupertinoIcons.map_fill,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'cities'),
              SubMenuItem(
                  label: 'Entity Feat',
                  icon: CupertinoIcons.slider_horizontal_3,
                  iconColor: const Color(0xFFEF4444),
                  routeName: 'entityFeatureSettings'),
              SubMenuItem(
                  label: 'User Map',
                  icon: CupertinoIcons.person_2_fill,
                  iconColor: const Color(0xFF10B981),
                  routeName: 'userReportMappings'),
              SubMenuItem(
                  label: 'Loc Map',
                  icon: CupertinoIcons.map_pin_ellipse,
                  iconColor: const Color(0xFFF59E0B),
                  routeName: 'workLocationMappings'),
              SubMenuItem(
                  label: 'KM Mapping',
                  icon: CupertinoIcons.speedometer,
                  iconColor: const Color(0xFF8B5CF6),
                  routeName: 'userKmMapping'),
              SubMenuItem(
                  label: 'T&E Policy',
                  icon: CupertinoIcons.doc_text_fill,
                  iconColor: const Color(0xFF06B6D4),
                  routeName: 'tePolicy'),
            ],
          }),
        ),
        MenuCard(
          label: 'Air Travel',
          icon: CupertinoIcons.airplane,
          iconColor: const Color(0xFF3F51B5),
          onTap: () => context.goNamed('airTicketRequests'),
        ),
        MenuCard(
          label: 'Profile',
          icon: CupertinoIcons.person_crop_circle,
          iconColor: const Color(0xFF64748B),
          onTap: () => context.goNamed('profile'),
        ),
      ];
    }

    // Role 6: RBE
    if (widget.roleId == 6) {
      return [
        MenuCard(
          label: 'Team Mgmt',
          icon: CupertinoIcons.person_2_fill,
          iconColor: const Color(0xFF3B82F6),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'Team Management',
            'items': [
              SubMenuItem(
                  label: 'Manage TP',
                  icon: CupertinoIcons.list_bullet,
                  iconColor: const Color(0xFFF59E0B),
                  routeName: 'caTourManage'),
              SubMenuItem(
                  label: 'DCR Apprv',
                  icon: CupertinoIcons.checkmark_shield_fill,
                  iconColor: const Color(0xFF10B981),
                  routeName: 'caTourDcr'),
              SubMenuItem(
                  label: 'Exp Apprv',
                  icon: CupertinoIcons.creditcard_fill,
                  iconColor: const Color(0xFF06B6D4),
                  routeName: 'expenseApprovals'),
            ],
          }),
        ),
        MenuCard(
          label: 'Air Travel',
          icon: CupertinoIcons.airplane,
          iconColor: const Color(0xFF3F51B5),
          onTap: () => context.goNamed('airTicketRequests'),
        ),
        MenuCard(
          label: 'Profile',
          icon: CupertinoIcons.person_crop_circle,
          iconColor: const Color(0xFF64748B),
          onTap: () => context.goNamed('profile'),
        ),
      ];
    }

    // Role 7: Logistics
    if (widget.roleId == 7) {
      return [
        MenuCard(
          label: 'Collections',
          icon: CupertinoIcons.doc_text_fill,
          iconColor: const Color(0xFFF59E0B),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'TP Collections',
            'items': [
              SubMenuItem(
                  label: 'Requests',
                  icon: CupertinoIcons.doc_on_clipboard,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'laCollectionRequests'),
              SubMenuItem(
                  label: 'Manage',
                  icon: CupertinoIcons.list_bullet,
                  iconColor: const Color(0xFFF59E0B),
                  routeName: 'laManageCollections'),
            ],
          }),
        ),
        MenuCard(
          label: 'Reports',
          icon: CupertinoIcons.chart_bar_square_fill,
          iconColor: const Color(0xFF10B981),
          onTap: () => context.pushNamed('subMenu', extra: {
            'title': 'Logistics Reports',
            'items': [
              SubMenuItem(
                  label: 'Warehouses',
                  icon: CupertinoIcons.building_2_fill,
                  iconColor: const Color(0xFF3B82F6),
                  routeName: 'laCollectionWarehouses'),
              SubMenuItem(
                  label: 'Plants',
                  icon: CupertinoIcons.chart_bar_square_fill,
                  iconColor: const Color(0xFF8B5CF6),
                  routeName: 'laPlantWarehouses'),
            ],
          }),
        ),
        MenuCard(
          label: 'Air Travel',
          icon: CupertinoIcons.airplane,
          iconColor: const Color(0xFF3F51B5),
          onTap: () => context.goNamed('airTicketRequests'),
        ),
        MenuCard(
          label: 'Profile',
          icon: CupertinoIcons.person_crop_circle,
          iconColor: const Color(0xFF64748B),
          onTap: () => context.goNamed('profile'),
        ),
      ];
    }

    // Default Field User
    return [
      MenuCard(
        label: 'Tour Plans',
        icon: CupertinoIcons.calendar,
        iconColor: const Color(0xFF3B82F6),
        onTap: () => context.goNamed('tourPlan'),
      ),
      if (widget.roleId == 8)
        MenuCard(
          label: 'Create Tour Plan',
          icon: CupertinoIcons.calendar_badge_plus,
          iconColor: const Color(0xFF10B981),
          onTap: () => context.goNamed('tourPlan'),
        ),
      MenuCard(
        label: 'Visits',
        icon: CupertinoIcons.map_pin_ellipse,
        iconColor: const Color(0xFFF59E0B),
        onTap: () => context.pushNamed('subMenu', extra: {
          'title': 'Visit Management',
          'items': [
            SubMenuItem(
                label: 'Manage',
                icon: CupertinoIcons.map_pin_ellipse,
                iconColor: const Color(0xFFF59E0B),
                routeName: 'manageVisits'),
            if (_isFieldUser)
              SubMenuItem(
                  label: 'Report',
                  icon: CupertinoIcons.doc_text_viewfinder,
                  iconColor: const Color(0xFF10B981),
                  routeName: 'reportVisits'),
          ],
        }),
      ),
      MenuCard(
        label: 'Expenses',
        icon: CupertinoIcons.money_dollar_circle,
        iconColor: const Color(0xFFEF4444),
        onTap: () => context.goNamed('expenses'),
      ),
      MenuCard(
        label: 'Approvals',
        icon: CupertinoIcons.checkmark_shield,
        iconColor: const Color(0xFF8B5CF6),
        onTap: () => context.goNamed('dcrApprovals'),
      ),
      MenuCard(
        label: 'T&E',
        icon: CupertinoIcons.briefcase,
        iconColor: const Color(0xFF06B6D4),
        onTap: () => context.goNamed('teExpenses'),
      ),
      MenuCard(
        label: 'Air Travel',
        icon: CupertinoIcons.airplane,
        iconColor: const Color(0xFF3F51B5),
        onTap: () => context.goNamed('airTicketRequests'),
      ),
      MenuCard(
        label: 'Profile',
        icon: CupertinoIcons.person_crop_circle,
        iconColor: const Color(0xFF64748B),
        onTap: () => context.goNamed('profile'),
      ),
    ];
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1E293B),
      ),
    );
  }
}
