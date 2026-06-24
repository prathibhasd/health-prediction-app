import 'package:flutter/cupertino.dart';
import '../../core/theme/app_colors.dart';

/// Describes a single feature grid card shown on the dashboard.
class FeatureCardConfig {
  final IconData icon;
  final String title;
  final String subtitle;
  final String routeName;
  final Color color;

  const FeatureCardConfig({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.routeName,
    required this.color,
  });
}

/// Returns the feature cards visible to a given [roleId].
///
/// Role gating rules:
/// - Manager roles (1, 2, 3, 6, 18, 19): see DCR Approvals and T&E Approvals.
/// - Field roles (not manager): see Report Visits and Air Travel.
/// - All roles: Tour Planning, Manage Visits, Expenses, T&E Expenses.
/// - Team Engagement: hidden for roleId 8, 9, 11, 19.
List<FeatureCardConfig> getFeatureCards(int roleId) {
  final isManager = [1, 2, 3, 6, 18, 19].contains(roleId);
  final isField = !isManager;
  final showTeamEngagement =
      roleId != 8 && roleId != 9 && roleId != 11 && roleId != 19;

  return [
    const FeatureCardConfig(
      icon: CupertinoIcons.map,
      title: 'Tour Planning',
      subtitle: 'Plan your daily field visits',
      routeName: 'tourPlan',
      color: AppColors.primary,
    ),
    const FeatureCardConfig(
      icon: CupertinoIcons.location,
      title: 'Manage Visits',
      subtitle: 'Track and manage your visits',
      routeName: 'manageVisits',
      color: AppColors.indigo,
    ),
    if (isField)
      const FeatureCardConfig(
        icon: CupertinoIcons.doc_text,
        title: 'Report Visits',
        subtitle: 'Submit and review visit reports',
        routeName: 'reportVisits',
        color: AppColors.teal,
      ),
    const FeatureCardConfig(
      icon: CupertinoIcons.creditcard,
      title: 'Expenses',
      subtitle: 'Submit and track expenses',
      routeName: 'expenses',
      color: AppColors.success,
    ),
    if (isManager)
      const FeatureCardConfig(
        icon: CupertinoIcons.checkmark_seal,
        title: 'DCR Approvals',
        subtitle: 'Review and approve daily call reports',
        routeName: 'dcrApprovals',
        color: AppColors.warning,
      ),
    const FeatureCardConfig(
      icon: CupertinoIcons.briefcase,
      title: 'T&E Expenses',
      subtitle: 'Manage travel & entertainment',
      routeName: 'teExpenses',
      color: AppColors.purple,
    ),
    if (isManager)
      const FeatureCardConfig(
        icon: CupertinoIcons.checkmark_seal_fill,
        title: 'T&E Approvals',
        subtitle: 'Approve team T&E requests',
        routeName: 'teApprovals',
        color: AppColors.danger,
      ),
    if (isField)
      const FeatureCardConfig(
        icon: CupertinoIcons.airplane,
        title: 'Air Travel',
        subtitle: 'Book and manage air travel',
        routeName: 'airTravel',
        color: AppColors.teal,
      ),
    if (showTeamEngagement)
      const FeatureCardConfig(
        icon: CupertinoIcons.person_3,
        title: 'Team Engagement',
        subtitle: 'Connect and collaborate with team',
        routeName: 'teamEngagement',
        color: AppColors.indigo,
      ),
    if ([1, 2].contains(roleId))
      const FeatureCardConfig(
        icon: CupertinoIcons.doc_text,
        title: 'T&E Policy',
        subtitle: 'Configure travel & expense policy',
        routeName: 'tePolicy',
        color: AppColors.teal,
      ),
  ];
}
