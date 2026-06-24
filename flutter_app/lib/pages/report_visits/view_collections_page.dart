import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/collection_detail_view.dart';

/// Read-only detail page for a single collection report.
/// Receives the [reportId] via GoRouter and fetches the full record.
class ViewCollectionsPage extends StatefulWidget {
  final int reportId;

  const ViewCollectionsPage({super.key, required this.reportId});

  @override
  State<ViewCollectionsPage> createState() => _ViewCollectionsPageState();
}

class _ViewCollectionsPageState extends State<ViewCollectionsPage> {
  CollectionReportModel? _report;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.get(UrlApi.reportVisitsCollection(widget.reportId));
    if (!mounted) return;
    if (res['success'] == true && res['data'] != null) {
      setState(() {
        _report = CollectionReportModel.fromJson(res['data'] as Map<String, dynamic>);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load report';
        _isLoading = false;
      });
    }
  }

  void _onEditTap() {
    context.pushNamed('editCollection', extra: _report).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.appleBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.appleSurface,
        border: const Border(bottom: BorderSide(color: AppColors.appleSecondary, width: 1)),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left, color: AppColors.appleBlue, size: 20),
        ),
        middle: Text(
          'Collection Report',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      child: SafeArea(
        child: _isLoading
            ? const _CollectionSkeleton()
            : _error != null
                ? Center(
                    child: Text(
                      _error!,
                      style: AppTypography.subheadline
                          .copyWith(color: AppColors.appleLabelSecondary),
                      textAlign: TextAlign.center,
                    ),
                  )
                : CollectionDetailView(
                    report: _report!,
                    onEditTap: _report!.isEditable ? _onEditTap : null,
                  ),
      ),
    );
  }
}

// ── Skeleton shown while the report is loading ────────────────────────────────

class _CollectionSkeleton extends StatelessWidget {
  const _CollectionSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor:     const Color(0xFFE5E5EA),
      highlightColor: const Color(0xFFF2F2F7),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: const [
          // Header card
          _SkeletonCard(
            child: Row(
              children: [
                _ShimmerBox(width: 4, height: 56, radius: 4),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ShimmerBox(width: 180, height: 16),
                      SizedBox(height: 6),
                      _ShimmerBox(width: 120, height: 12),
                      SizedBox(height: 4),
                      _ShimmerBox(width: 90, height: 11),
                    ],
                  ),
                ),
                _ShimmerBox(width: 70, height: 26, radius: 20),
              ],
            ),
          ),
          SizedBox(height: 12),

          // Blood Units section
          _SkeletonSectionHeader(label: 'BLOOD UNITS COLLECTED'),
          _SkeletonCard(
            child: Column(
              children: [
                _SkeletonUnitRow(labelWidth: 100),
                _SkeletonUnitRow(labelWidth: 80),
                _SkeletonUnitRow(labelWidth: 60),
                _SkeletonUnitRow(labelWidth: 90),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 4, top: 6, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [_ShimmerBox(width: 90, height: 13)],
            ),
          ),

          // Donor Activity section
          _SkeletonSectionHeader(label: 'DONOR ACTIVITY'),
          _SkeletonCard(
            child: Column(
              children: [
                _SkeletonUnitRow(labelWidth: 155),
                _SkeletonUnitRow(labelWidth: 110),
                _SkeletonUnitRow(labelWidth: 130),
              ],
            ),
          ),
          SizedBox(height: 12),

          // Remarks section
          _SkeletonSectionHeader(label: 'REMARKS'),
          _SkeletonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ShimmerBox(width: double.infinity, height: 13),
                SizedBox(height: 6),
                _ShimmerBox(width: 200, height: 13),
              ],
            ),
          ),
          SizedBox(height: 12),

          // Documents section
          _SkeletonSectionHeader(label: 'DOCUMENTS'),
          _SkeletonCard(
            child: Column(
              children: [
                _SkeletonDocRow(),
                _SkeletonDocRow(),
                _SkeletonDocRow(),
              ],
            ),
          ),
          SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SkeletonSectionHeader extends StatelessWidget {
  final String label;
  const _SkeletonSectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6, top: 2),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: AppColors.appleLabelSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final Widget child;
  const _SkeletonCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.appleSurface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.appleLabelPrimary.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  final double  width;
  final double  height;
  final double  radius;
  const _ShimmerBox({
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
        color:        AppColors.appleSecondary,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

// One label + value placeholder row (used in blood-units and donor sections)
class _SkeletonUnitRow extends StatelessWidget {
  final double labelWidth;
  const _SkeletonUnitRow({required this.labelWidth});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _ShimmerBox(width: labelWidth, height: 13),
          const Spacer(),
          const _ShimmerBox(width: 40, height: 13),
        ],
      ),
    );
  }
}

// Icon + filename placeholder row (used in documents section)
class _SkeletonDocRow extends StatelessWidget {
  const _SkeletonDocRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _ShimmerBox(width: 32, height: 32, radius: 8),
          SizedBox(width: 10),
          _ShimmerBox(width: 140, height: 13),
        ],
      ),
    );
  }
}
