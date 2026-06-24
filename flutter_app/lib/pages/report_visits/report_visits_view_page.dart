import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Scaffold, AppBar, Icons;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/report_visits_list_view.dart';
import '../../views/report_visits/widgets/travel_info_dialog.dart';
import 'tour_plan_visits_page.dart';
import 'update_visit_form_page.dart';
import 'update_visit_report_page.dart';

/// State owner for the Visits List screen.
/// Receives [date] from the calendar (via GoRouter extra).
/// Loads: tour plans + collection reports + DCR status for the date.
class ReportVisitsViewPage extends StatefulWidget {
  final DateTime date;

  const ReportVisitsViewPage({super.key, required this.date});

  @override
  State<ReportVisitsViewPage> createState() => _ReportVisitsViewPageState();
}

class _ReportVisitsViewPageState extends State<ReportVisitsViewPage> {
  List<CollectionReportModel> _reports   = [];
  List<TourPlanModel>         _tourPlans = [];
  DailyVisitReportModel?      _dcr;
  String?                     _error;
  bool                        _isLoading    = false;
  bool                        _isSubmitting = false;
  String                      _search       = '';
  /// Blood bank IDs of tour plans that the user submitted a visit report for
  /// in this session. Drives the DCR banner + disables the Update button
  /// immediately — without waiting for an API reload.
  final Set<String> _submittedPlanIds = {};

  @override
  void initState() {
    super.initState();
    _loadDay();
  }

  String get _dateStr => DateFormat('yyyy-MM-dd').format(widget.date);

  Future<void> _loadDay() async {
    setState(() {
      _isLoading = true;
      _error     = null;
    });

    final results = await Future.wait([
      ApiService.get(UrlApi.reportVisitsDay,
          queryParams: {'date': _dateStr}),
      ApiService.get(UrlApi.reportVisitsDcrStatus,
          queryParams: {'date': _dateStr}),
      ApiService.get(UrlApi.tourPlans,
          queryParams: {'date': _dateStr}),
    ]);

    if (!mounted) return;

    // Collection reports
    if (results[0]['success'] == true) {
      final rows = results[0]['data'] as List<dynamic>? ?? [];
      _reports = rows
          .map((r) =>
              CollectionReportModel.fromJson(r as Map<String, dynamic>))
          .toList();
    } else {
      _error = results[0]['error']?.toString() ?? 'Failed to load reports';
    }

    // DCR status
    if (results[1]['success'] == true && results[1]['data'] != null) {
      _dcr = DailyVisitReportModel.fromJson(
          results[1]['data'] as Map<String, dynamic>);
    } else {
      _dcr = null;
    }

    // Tour plans for the day
    if (results[2]['success'] == true) {
      final rows = results[2]['data'] as List<dynamic>? ?? [];
      _tourPlans = rows
          .map((r) =>
              TourPlanModel.fromJson(r as Map<String, dynamic>))
          .toList();
    } else {
      _tourPlans = [];
    }

    setState(() => _isLoading = false);
  }

  // DCR submit is eligible when:
  //   • DCR is not already submitted/approved
  //   • Date is today or in the past
  //   • DCR is not already submitted/approved
  //   • Date is today or in the past
  //   • At least one report exists OR a tour plan visit was just saved
  bool get _canSubmitDcr {
    if (_dcr != null && !_dcr!.canSubmitFinalDCR) return false;
    final now      = DateTime.now();
    final todayDay = DateTime(now.year, now.month, now.day);
    final planDay  = DateTime(
        widget.date.year, widget.date.month, widget.date.day);
    if (planDay.isAfter(todayDay)) return false;
    return _reports.isNotEmpty || _submittedPlanIds.isNotEmpty;
  }

  Set<String> get _reportedBloodBankIds => {
    ..._reports.map((r) => r.bloodBankId.toString()),
    ..._submittedPlanIds,
  };

  // ── Navigation ──────────────────────────────────────────────────────────────

  void _onAddTap() {
    Navigator.of(context).push(CupertinoPageRoute<bool>(
      builder: (_) => UpdateVisitReportPage(
        plan: TourPlanModel(
          id:           '0',
          date:         widget.date,
          bloodBankName: '',
          bloodBankId:  '0',
          city:         '',
          type:         TourPlanType.collection,
          status:       TourPlanStatus.pending,
          isEditable:   true,
          isCancellable: false,
          isDeletable:  false,
        ),
        date: widget.date,
      ),
    )).then((saved) { if (saved == true) _loadDay(); });
  }

  void _onTourPlanUpdateTap(TourPlanModel plan) {
    Navigator.of(context).push(CupertinoPageRoute<bool>(
      builder: (_) => UpdateVisitFormPage(plan: plan, date: widget.date),
    )).then((saved) {
      if (saved == true && mounted) {
        setState(() => _submittedPlanIds.add(plan.bloodBankId));
        _loadDay();
      }
    });
  }

  void _onTourPlanViewTap(TourPlanModel plan) {
    Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => TourPlanVisitsPage(plan: plan, date: widget.date),
    )).then((_) => _loadDay());
  }

  void _onViewReport(CollectionReportModel report) {
    context
        .pushNamed('viewCollection',
            pathParameters: {'reportId': report.id.toString()})
        .then((_) => _loadDay());
  }

  void _onEditReport(CollectionReportModel report) {
    context
        .pushNamed('editCollection', extra: report)
        .then((_) => _loadDay());
  }

  // ── DCR submit ──────────────────────────────────────────────────────────────

  void _onFinalDcrSubmit() {
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TravelInfoDialog(
        isSubmitting: _isSubmitting,
        onConfirm:    _submitDcr,
      ),
    );
  }

  Future<void> _submitDcr(
      String travelMode, int? kmTravelled, String? remarks) async {
    setState(() => _isSubmitting = true);

    final body = <String, dynamic>{
      'date':        _dateStr,
      'travelMode':  travelMode,
    };
    if (kmTravelled != null) { body['kmTravelled'] = kmTravelled; }
    if (remarks != null && remarks.isNotEmpty) { body['travelRemarks'] = remarks; }

    final res = await ApiService.post(
      UrlApi.reportVisitsDcrSubmit,
      body,
      auth: true,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.of(context).pop(); // close travel dialog

    if (res['success'] == true) {
      _loadDay();
    } else {
      _showError(res['error']?.toString() ?? 'Failed to submit DCR');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('d MMM yyyy').format(widget.date);

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded,
              color: AppColors.primary, size: 28),
        ),
        title: Text(
          dateLabel,
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _onAddTap,
            child: const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(CupertinoIcons.plus,
                  color: AppColors.primary, size: 22),
            ),
          ),
        ],
      ),
      body: ReportVisitsListView(
        date:                widget.date,
        tourPlans:           _tourPlans,
        reports:             _reports,
        dcr:                 _dcr,
        isLoading:           _isLoading,
        error:               _error,
        search:              _search,
        onSearchChanged:     (v) => setState(() => _search = v),
        onTourPlanUpdateTap: _onTourPlanUpdateTap,
        onTourPlanViewTap:   _onTourPlanViewTap,
        onViewReport:        _onViewReport,
        onEditReport:        _onEditReport,
        onAddTap:            _onAddTap,
        canSubmitDcr:        _canSubmitDcr,
        isSubmitting:        _isSubmitting,
        onFinalDcrSubmit:    _onFinalDcrSubmit,
        onRefresh:           _loadDay,
        reportedBloodBankIds: _reportedBloodBankIds,
      ),
    );
  }
}

