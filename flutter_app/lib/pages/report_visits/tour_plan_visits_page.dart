import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../models/visit_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/widgets/travel_info_dialog.dart';
import '../manage_visits/manage_visits_detail_page.dart';

/// Intermediate page shown when the user taps "Update Report" on a tour plan.
/// Loads all visits for that tour plan and shows each with "View" and "Update" buttons.
class TourPlanVisitsPage extends StatefulWidget {
  final TourPlanModel plan;
  final DateTime      date;

  const TourPlanVisitsPage({
    super.key,
    required this.plan,
    required this.date,
  });

  @override
  State<TourPlanVisitsPage> createState() => _TourPlanVisitsPageState();
}

class _TourPlanVisitsPageState extends State<TourPlanVisitsPage> {
  List<VisitModel> _visits         = [];
  bool             _isLoading      = true;
  bool             _isDcrSubmitting = false;
  String?          _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error     = null;
    });

    final tourPlanId = int.tryParse(widget.plan.id) ?? 0;
    final res = await ApiService.getTourPlanVisits(tourPlanId);

    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _visits = rows.map((r) {
          final v = VisitModel.fromJson(r as Map<String, dynamic>);
          // Fill blood bank / city from parent plan when API omits them
          return v.copyWith(
            bloodBankName: v.bloodBankName.isEmpty ? widget.plan.bloodBankName : null,
            bloodBankId:   (v.bloodBankId.isEmpty || v.bloodBankId == '0') ? widget.plan.bloodBankId : null,
            city:          v.city.isEmpty ? widget.plan.city : null,
          );
        }).toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load visits';
        _isLoading = false;
      });
    }
  }

  void _onView(VisitModel visit) {
    Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => ManageVisitsDetailPage(visit: visit),
    ));
  }

  void _onFinalDcrSubmit() {
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TravelInfoDialog(
        isSubmitting: _isDcrSubmitting,
        onConfirm:    _submitDcr,
      ),
    );
  }

  Future<void> _submitDcr(
      String travelMode, int? kmTravelled, String? remarks) async {
    setState(() => _isDcrSubmitting = true);

    final body = <String, dynamic>{
      'date':       DateFormat('yyyy-MM-dd').format(widget.date),
      'travelMode': travelMode,
      if (kmTravelled != null) 'kmTravelled': kmTravelled,
      if (remarks != null && remarks.isNotEmpty) 'travelRemarks': remarks,
    };

    final res = await ApiService.post(
      UrlApi.reportVisitsDcrSubmit,
      body,
      auth: true,
    );

    if (!mounted) return;
    setState(() => _isDcrSubmitting = false);
    Navigator.of(context).pop(); // close dialog

    if (res['success'] != true) {
      showCupertinoDialog<void>(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: const Text('Error'),
          content: Text(res['error']?.toString() ?? 'Failed to submit DCR'),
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

  @override
  Widget build(BuildContext context) {
    final title = widget.plan.bloodBankName.isNotEmpty
        ? widget.plan.bloodBankName
        : widget.plan.city;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(
          bottom: BorderSide(color: AppColors.appleSecondary, width: 1),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        middle: Text(
          title,
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      child: SafeArea(
        child: _isLoading
            ? const _VisitsSkeleton()
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _load)
                : _visits.isEmpty
                    ? const _EmptyState()
                    : Column(
                        children: [
                          // DCR Submit banner — shown once visits are loaded
                          GestureDetector(
                            onTap: _isDcrSubmitting ? null : _onFinalDcrSubmit,
                            child: Container(
                              color: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.checkmark_seal_fill,
                                    color: CupertinoColors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Visit reports saved — tap to Submit DCR',
                                      style: AppTypography.subheadline.copyWith(
                                        color: CupertinoColors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (_isDcrSubmitting)
                                    const CupertinoActivityIndicator(
                                      color: CupertinoColors.white,
                                      radius: 8,
                                    )
                                  else
                                    const Icon(
                                      CupertinoIcons.chevron_right,
                                      color: CupertinoColors.white,
                                      size: 14,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              itemCount: _visits.length,
                              itemBuilder: (_, i) => _VisitCard(
                                visit:  _visits[i],
                                onView: () => _onView(_visits[i]),
                              ),
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}

// ── Visit Card ─────────────────────────────────────────────────────────────────

class _VisitCard extends StatelessWidget {
  final VisitModel   visit;
  final VoidCallback onView;

  const _VisitCard({
    required this.visit,
    required this.onView,
  });

  Color get _statusColor => visit.dcrStatus.color;
  Color get _typeColor   => visit.visitType.color;

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('d MMM yyyy').format(visit.visitDate);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _typeColor.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type + status chips
            Row(
              children: [
                _Chip(label: visit.visitType.label, color: _typeColor),
                const SizedBox(width: 6),
                _Chip(
                  label: visit.dcrStatus.label,
                  color: _statusColor,
                  subtle: true,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Blood bank name
            Text(
              visit.bloodBankName.isNotEmpty
                  ? visit.bloodBankName
                  : visit.city,
              style: AppTypography.subheadline
                  .copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),

            // Meta row
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (visit.city.isNotEmpty)
                  _MetaItem(
                    icon: CupertinoIcons.location,
                    text: visit.city,
                  ),
                _MetaItem(
                  icon: CupertinoIcons.calendar,
                  text: dateLabel,
                ),
                if (visit.collectedUnits != null)
                  _MetaItem(
                    icon: CupertinoIcons.drop,
                    text: '${visit.collectedUnits} units',
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // View button only — once a visit report is submitted it is read-only
            _ActionButton(
              label: 'View',
              icon: CupertinoIcons.eye,
              color: AppColors.primary,
              subtle: true,
              onTap: onView,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared small widgets ───────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  final String label;
  final Color  color;
  final bool   subtle;

  const _Chip({required this.label, required this.color, this.subtle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: subtle ? color.withOpacity(0.10) : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String   text;

  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.footnote
              .copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String     label;
  final IconData   icon;
  final Color      color;
  final bool       subtle;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.subtle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: subtle ? color.withOpacity(0.10) : color,
          borderRadius: BorderRadius.circular(10),
          border: subtle ? Border.all(color: color.withOpacity(0.30)) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: subtle ? color : AppColors.cardBackground,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.subheadline.copyWith(
                color: subtle ? color : AppColors.cardBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty / Error states ───────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(CupertinoIcons.calendar_badge_minus,
                  size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'No Visits Found',
              style: AppTypography.title3
                  .copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'No visits are linked to this tour plan.',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 40, color: AppColors.appleRed),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: AppTypography.headline
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Retry',
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.cardBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Skeleton shown while visits are loading ────────────────────────────────────

class _VisitsSkeleton extends StatelessWidget {
  const _VisitsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor:      const Color(0xFFE5E5EA),
      highlightColor: const Color(0xFFF2F2F7),
      child: ListView.builder(
        padding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount:   3,
        itemBuilder: (_, __) => const _VisitCardSkeleton(),
      ),
    );
  }
}

class _VisitCardSkeleton extends StatelessWidget {
  const _VisitCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.separator),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type + status chips
          Row(
            children: [
              _SBox(width: 80, height: 22, radius: 6),
              SizedBox(width: 6),
              _SBox(width: 64, height: 22, radius: 6),
            ],
          ),
          SizedBox(height: 12),
          // Blood bank name
          _SBox(width: 180, height: 16),
          SizedBox(height: 8),
          // Meta row — location · date · units
          Row(
            children: [
              _SBox(width: 80, height: 12),
              SizedBox(width: 12),
              _SBox(width: 90, height: 12),
              SizedBox(width: 12),
              _SBox(width: 60, height: 12),
            ],
          ),
          SizedBox(height: 14),
          // View + Update buttons
          Row(
            children: [
              Expanded(child: _SBox(width: double.infinity, height: 38, radius: 10)),
              SizedBox(width: 8),
              Expanded(child: _SBox(width: double.infinity, height: 38, radius: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  const _SBox({
    required this.width,
    required this.height,
    this.radius = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  width == double.infinity ? null : width,
      height: height,
      decoration: BoxDecoration(
        color:        AppColors.separator,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
