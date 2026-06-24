// Phase 7 — DCR Approvals | Manager workflow
import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/dcr_model.dart';
import 'dcr_approvals_view_mobile.dart';
import 'dcr_approvals_view_tablet.dart';
import 'dcr_approvals_view_web.dart';

/// Dispatches to the correct platform-specific DCR approvals view.
class DcrApprovalsView extends StatelessWidget {
  // ── Data ──────────────────────────────────────────────────────────
  final List<DcrSubmission>   submissions;
  final DcrCounts             counts;
  final String?               statusFilter;
  final String                dateFrom;
  final String                dateTo;
  final String                search;
  final DcrSubmission?        selected;
  final Set<int>              checkedIds;
  final bool                  isLoading;
  final bool                  isLoadMore;
  final bool                  isActing;
  final bool                  isBulking;
  final bool                  hasMore;
  final String?               error;
  final bool                  isManager;
  final TextEditingController remarksCtrl;

  // ── Callbacks ─────────────────────────────────────────────────────
  final ValueChanged<String?>        onStatusChanged;
  final ValueChanged<String>         onDateFromChanged;
  final ValueChanged<String>         onDateToChanged;
  final ValueChanged<String>         onSearchChanged;
  final ValueChanged<DcrSubmission>  onMobileCardTap;
  final ValueChanged<DcrSubmission>  onWebRowTap;
  final ValueChanged<DcrSubmission>  onTabletRowTap;
  final VoidCallback                 onClosePanel;
  final void Function(int, bool)     onCheckToggle;
  final VoidCallback                 onClearChecked;
  final ValueChanged<int>            onApprove;
  final void Function(int, String)   onReject;
  final VoidCallback                 onBulkApprove;
  final VoidCallback                 onLoadMore;
  final Future<void> Function()      onRefresh;

  const DcrApprovalsView({
    super.key,
    required this.submissions,
    required this.counts,
    required this.statusFilter,
    required this.dateFrom,
    required this.dateTo,
    required this.search,
    required this.selected,
    required this.checkedIds,
    required this.isLoading,
    required this.isLoadMore,
    required this.isActing,
    required this.isBulking,
    required this.hasMore,
    required this.error,
    required this.isManager,
    required this.remarksCtrl,
    required this.onStatusChanged,
    required this.onDateFromChanged,
    required this.onDateToChanged,
    required this.onSearchChanged,
    required this.onMobileCardTap,
    required this.onWebRowTap,
    required this.onTabletRowTap,
    required this.onClosePanel,
    required this.onCheckToggle,
    required this.onClearChecked,
    required this.onApprove,
    required this.onReject,
    required this.onBulkApprove,
    required this.onLoadMore,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) {
      return DcrApprovalsViewWeb(
        submissions:      submissions,
        counts:           counts,
        statusFilter:     statusFilter,
        dateFrom:         dateFrom,
        dateTo:           dateTo,
        search:           search,
        selected:         selected,
        checkedIds:       checkedIds,
        isLoading:        isLoading,
        isActing:         isActing,
        isBulking:        isBulking,
        error:            error,
        isManager:        isManager,
        remarksCtrl:      remarksCtrl,
        onStatusChanged:  onStatusChanged,
        onDateFromChanged: onDateFromChanged,
        onDateToChanged:  onDateToChanged,
        onSearchChanged:  onSearchChanged,
        onRowTap:         onWebRowTap,
        onClosePanel:     onClosePanel,
        onCheckToggle:    (id) => (v) => onCheckToggle(id, v),
        onClearChecked:   onClearChecked,
        onApprove:        onApprove,
        onReject:         onReject,
        onBulkApprove:    onBulkApprove,
        onRefresh:        onRefresh,
      );
    }

    if (DeviceHelper.isTablet(context)) {
      return DcrApprovalsViewTablet(
        submissions:       submissions,
        counts:            counts,
        statusFilter:      statusFilter,
        dateFrom:          dateFrom,
        dateTo:            dateTo,
        selected:          selected,
        isLoading:         isLoading,
        isLoadMore:        isLoadMore,
        isActing:          isActing,
        error:             error,
        isManager:         isManager,
        remarksCtrl:       remarksCtrl,
        onStatusChanged:   onStatusChanged,
        onDateFromChanged: onDateFromChanged,
        onDateToChanged:   onDateToChanged,
        onRowTap:          onTabletRowTap,
        onClosePanel:      onClosePanel,
        onApprove:         onApprove,
        onReject:          onReject,
        onRefresh:         onRefresh,
        onLoadMore:        onLoadMore,
      );
    }

    // Mobile
    return DcrApprovalsViewMobile(
      submissions:       submissions,
      counts:            counts,
      statusFilter:      statusFilter,
      dateFrom:          dateFrom,
      dateTo:            dateTo,
      search:            search,
      isLoading:         isLoading,
      isLoadMore:        isLoadMore,
      error:             error,
      onStatusChanged:   onStatusChanged,
      onDateFromChanged: onDateFromChanged,
      onDateToChanged:   onDateToChanged,
      onSearchChanged:   onSearchChanged,
      onCardTap:         onMobileCardTap,
      onRefresh:         onRefresh,
      onLoadMore:        onLoadMore,
    );
  }
}
