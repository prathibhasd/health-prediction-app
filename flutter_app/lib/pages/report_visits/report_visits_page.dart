import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Scaffold, AppBar;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/report_visits_calender_view.dart';
import '../../views/report_visits/widgets/travel_info_dialog.dart';
import 'report_visits_day_plans_page.dart';
import 'tour_plan_visits_page.dart';
import 'update_visit_form_page.dart';

/// Calendar-first Report Visits screen.
///
/// Loads tour plans for the focused month, renders them as coloured dots on the
/// calendar. Tapping a date lists that day's assigned tour plans inline below
/// the calendar. Each plan has an "Update Report" button and a "View Full Day" link.
class ReportVisitsPage extends StatefulWidget {
  const ReportVisitsPage({super.key});

  @override
  State<ReportVisitsPage> createState() => _ReportVisitsPageState();
}

class _ReportVisitsPageState extends State<ReportVisitsPage> {
  DateTime  _focusedDay  = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<TourPlanModel>> _events = {};
  bool _isLoading      = false;
  bool _isSubmitting   = false;
  bool _hasSavedReport = false; // true when ≥1 collection_report exists for _selectedDay
  final Set<String> _submittedPlanIds = {}; // plan IDs submitted this session

  @override
  void initState() {
    super.initState();
    _loadMonth(_focusedDay);
  }

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadMonth(DateTime month) async {
    setState(() => _isLoading = true);
    final res = await ApiService.get(
      UrlApi.tourPlans,
      queryParams: {
        'month': month.month.toString(),
        'year':  month.year.toString(),
      },
    );
    if (!mounted) return;
    final map = <DateTime, List<TourPlanModel>>{};
    if (res['success'] == true) {
      for (final r in (res['data'] as List<dynamic>? ?? [])) {
        final plan = TourPlanModel.fromJson(r as Map<String, dynamic>);
        final key  = _dayKey(plan.date);
        map.putIfAbsent(key, () => []).add(plan);
      }
    }
    setState(() {
      _events    = map;
      _isLoading = false;
    });
  }

  List<TourPlanModel> _plansForDay(DateTime d) =>
      _events[_dayKey(d)] ?? [];

  void _onDaySelected(DateTime selected, DateTime focused) {
    setState(() {
      _selectedDay = selected;
      _focusedDay  = focused;
    });
    // Load saved reports for the newly selected day so the DCR banner
    // appears immediately if reports already exist for that date.
    _checkSavedReports();
  }

  // Calls /report-visits/day for the selected date and sets _hasSavedReport.
  // This is called after form submission to refresh the data.
  Future<void> _checkSavedReports() async {
    final day = _selectedDay;
    if (day == null) {
      developer.log('[ReportVisits] No selected day, skipping report check', 
        name: 'REPORT_VISITS_PAGE');
      return;
    }
    
    final dateStr = DateFormat('yyyy-MM-dd').format(day);
    developer.log('[ReportVisits] Checking saved reports for date: $dateStr', 
      name: 'REPORT_VISITS_PAGE');
    
    try {
      final res = await ApiService.get(
        UrlApi.reportVisitsDay,
        queryParams: {'date': dateStr},
      );
      
      if (!mounted) return;
      
      final rows = res['success'] == true
          ? (res['data'] as List<dynamic>? ?? [])
          : [];
      
      developer.log('[ReportVisits] Found ${rows.length} saved reports for $dateStr',
        name: 'REPORT_VISITS_PAGE');
      
      setState(() => _hasSavedReport = rows.isNotEmpty);
    } catch (e, stackTrace) {
      developer.log('[ReportVisits] Error checking saved reports: $e',
        name: 'REPORT_VISITS_PAGE',
        error: e,
        stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _hasSavedReport = false);
    }
  }

  void _onTourPlanUpdateTap(TourPlanModel plan) {
    developer.log('[ReportVisits] Opening update form for plan: ${plan.id}',
      name: 'REPORT_VISITS_PAGE');
    
    Navigator.of(context).push(CupertinoPageRoute<bool>(
      builder: (_) => UpdateVisitFormPage(
        plan: plan,
        date: _selectedDay ?? DateTime.now(),
      ),
    )).then((saved) async {
      if (!mounted) {
        developer.log('[ReportVisits] Widget unmounted after form close',
          name: 'REPORT_VISITS_PAGE');
        return;
      }
      
      if (saved == true) {
        developer.log('[ReportVisits] Form submitted successfully, refreshing data',
          name: 'REPORT_VISITS_PAGE');
        
        // Immediately mark as submitted so the banner appears before the API round-trip.
        setState(() => _submittedPlanIds.add(plan.id));
        
        // Add a small delay to ensure backend has fully processed the submission
        await Future.delayed(const Duration(milliseconds: 500));
        
        if (!mounted) return;
        
        // Always refresh from API — covers both success and the edge case where
        // a report already existed before this session.
        await _checkSavedReports();
      } else {
        developer.log('[ReportVisits] Form closed without submission',
          name: 'REPORT_VISITS_PAGE');
        // Even if form was closed without submission, refresh to show any changes
        await _checkSavedReports();
      }
    });
  }

  void _onTourPlanViewTap(TourPlanModel plan) {
    Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => TourPlanVisitsPage(
        plan: plan,
        date: _selectedDay ?? DateTime.now(),
      ),
    ));
  }

  bool get _canSubmitDcr => _hasSavedReport || _submittedPlanIds.isNotEmpty;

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
    if (_selectedDay == null) {
      developer.log('[ReportVisits] No selected day for DCR submission',
        name: 'REPORT_VISITS_PAGE');
      return;
    }
    
    setState(() => _isSubmitting = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    
    developer.log('[ReportVisits] Submitting DCR for date: $dateStr, mode: $travelMode',
      name: 'REPORT_VISITS_PAGE');
    
    try {
      final body = <String, dynamic>{
        'date':       dateStr,
        'travelMode': travelMode,
        if (kmTravelled != null) 'kmTravelled': kmTravelled,
        if (remarks != null && remarks.isNotEmpty) 'travelRemarks': remarks,
      };
      
      final res = await ApiService.post(
        UrlApi.reportVisitsDcrSubmit,
        body,
        auth: true,
      );
      
      developer.log('[ReportVisits] DCR submission response: success=${res['success']}',
        name: 'REPORT_VISITS_PAGE');
      
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      // Close the travel info dialog first (pop dialog, not page)
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      if (res['success'] == true) {
        developer.log('[ReportVisits] DCR submitted successfully',
          name: 'REPORT_VISITS_PAGE');
        setState(() {
          _submittedPlanIds.clear();
          _hasSavedReport = false;
        });

        // Show success notification matching the user's request
        await showCupertinoDialog<void>(
          context: context,
          builder: (ctx) => CupertinoAlertDialog(
            title: const Text('DCR Submitted'),
            content: const Text(
                'Your DCR has been submitted and directed to CA & RBE for approval.'),
            actions: [
              CupertinoDialogAction(
                child: const Text('OK'),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      } else {
        final errorMsg = res['error']?.toString() ?? 'Failed to submit DCR';
        developer.log('[ReportVisits] DCR submission failed: $errorMsg',
          name: 'REPORT_VISITS_PAGE');
        showCupertinoDialog<void>(
          context: context,
          builder: (_) => CupertinoAlertDialog(
            title: const Text('Error'),
            content: Text(errorMsg),
            actions: [
              CupertinoDialogAction(
                child: const Text('OK'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        );
      }
    } catch (e, stackTrace) {
      developer.log('[ReportVisits] Exception during DCR submission: $e',
        name: 'REPORT_VISITS_PAGE',
        error: e,
        stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      
      // Close the travel info dialog first (pop dialog, not page)
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      showCupertinoDialog<void>(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: const Text('Error'),
          content: Text('An unexpected error occurred: ${e.toString()}'),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }
  }

  void _onViewFullDay() {
    final day   = _selectedDay ?? DateTime.now();
    final plans = _plansForDay(day);
    Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => ReportVisitsDayPlansPage(date: day, plans: plans),
    )).then((_) {
      // Refresh so the banner reflects any reports saved inside the day-plans screen.
      if (!mounted) return;
      _checkSavedReports();
    });
  }

  void _onPageChanged(DateTime focused) {
    setState(() => _focusedDay = focused);
    _loadMonth(focused);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Report Visits',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: CupertinoActivityIndicator(radius: 8),
            ),
        ],
      ),
      body: ReportVisitsCalenderView(
        focusedDay:          _focusedDay,
        selectedDay:         _selectedDay,
        events:              _events,
        plansForDay:         _plansForDay,
        onDaySelected:       _onDaySelected,
        onPageChanged:       _onPageChanged,
        onTourPlanUpdateTap: _onTourPlanUpdateTap,
        onTourPlanViewTap:   _onTourPlanViewTap,
        onViewFullDay:       _onViewFullDay,
        submittedPlanIds:    _submittedPlanIds,
        canSubmitDcr:        _canSubmitDcr,
        isSubmitting:        _isSubmitting,
        onFinalDcrSubmit:    _onFinalDcrSubmit,
      ),
    );
  }
}
