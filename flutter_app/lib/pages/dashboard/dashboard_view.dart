import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../views/dashboard/dashboard_view_mobile.dart';
import '../../views/dashboard/dashboard_view_tablet.dart';
import '../../views/dashboard/dashboard_view_web.dart';

/// Pure UI dispatcher — selects the correct platform layout.
/// Receives all state from DashboardPage; never calls APIs directly.
class DashboardView extends StatelessWidget {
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

  const DashboardView({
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
  Widget build(BuildContext context) {
    if (DeviceHelper.isMobile(context)) {
      return DashboardViewMobile(
        roleId: roleId,
        userName: userName,
        profilePicUrl: profilePicUrl,
        isLoadingStats: isLoadingStats,
        statsError: statsError,
        bloodBanksCount: bloodBanksCount,
        warehousesCount: warehousesCount,
        agentsCount: agentsCount,
        sourcingVisitsCount: sourcingVisitsCount,
        collectionVisitsCount: collectionVisitsCount,
        sourcingTrendPercent: sourcingTrendPercent,
        collectionTrendPercent: collectionTrendPercent,
        totalVisitsTrendPercent: totalVisitsTrendPercent,
        isCheckedIn: isCheckedIn,
        isCheckingInOut: isCheckingInOut,
        checkInTime: checkInTime,
        isNonFieldWork: isNonFieldWork,
        isSavingNonFieldWork: isSavingNonFieldWork,
        onRefresh: onRefresh,
        onCheckIn: onCheckIn,
        onCheckOut: onCheckOut,
        onNonFieldWorkPressed: onNonFieldWorkPressed,
        onRetryStats: onRetryStats,
      );
    }

    if (DeviceHelper.isTablet(context)) {
      return DashboardViewTablet(
        roleId: roleId,
        userName: userName,
        profilePicUrl: profilePicUrl,
        isLoadingStats: isLoadingStats,
        statsError: statsError,
        bloodBanksCount: bloodBanksCount,
        warehousesCount: warehousesCount,
        agentsCount: agentsCount,
        sourcingVisitsCount: sourcingVisitsCount,
        collectionVisitsCount: collectionVisitsCount,
        sourcingTrendPercent: sourcingTrendPercent,
        collectionTrendPercent: collectionTrendPercent,
        totalVisitsTrendPercent: totalVisitsTrendPercent,
        isCheckedIn: isCheckedIn,
        isCheckingInOut: isCheckingInOut,
        checkInTime: checkInTime,
        isNonFieldWork: isNonFieldWork,
        isSavingNonFieldWork: isSavingNonFieldWork,
        onRefresh: onRefresh,
        onCheckIn: onCheckIn,
        onCheckOut: onCheckOut,
        onNonFieldWorkPressed: onNonFieldWorkPressed,
        onRetryStats: onRetryStats,
      );
    }

    return DashboardViewWeb(
      roleId: roleId,
      userName: userName,
      profilePicUrl: profilePicUrl,
      isLoadingStats: isLoadingStats,
      statsError: statsError,
      bloodBanksCount: bloodBanksCount,
      warehousesCount: warehousesCount,
      agentsCount: agentsCount,
      sourcingVisitsCount: sourcingVisitsCount,
      collectionVisitsCount: collectionVisitsCount,
      sourcingTrendPercent: sourcingTrendPercent,
      collectionTrendPercent: collectionTrendPercent,
      totalVisitsTrendPercent: totalVisitsTrendPercent,
      isCheckedIn: isCheckedIn,
      isCheckingInOut: isCheckingInOut,
      checkInTime: checkInTime,
      isNonFieldWork: isNonFieldWork,
      isSavingNonFieldWork: isSavingNonFieldWork,
      onRefresh: onRefresh,
      onCheckIn: onCheckIn,
      onCheckOut: onCheckOut,
      onNonFieldWorkPressed: onNonFieldWorkPressed,
      onRetryStats: onRetryStats,
    );
  }
}
