import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import '../../url_api.dart';
import '../../views/manage_visits/widgets/visit_card.dart';

/// Manage Visits page for Company Admin (role_id = 2).
/// Adds executive + month filters on top of the existing visit list.
class CaManageVisitsPage extends StatefulWidget {
  const CaManageVisitsPage({super.key});

  @override
  State<CaManageVisitsPage> createState() => _CaManageVisitsPageState();
}

class _CaManageVisitsPageState extends State<CaManageVisitsPage> {
  // ── Executives ────────────────────────────────────────────────────────────
  List<_ExecOption> _execs = [];
  _ExecOption? _selectedExec;
  bool _loadingExecs = true;

  // ── Month ─────────────────────────────────────────────────────────────────
  late DateTime _selectedMonth;

  // ── Visits ────────────────────────────────────────────────────────────────
  List<VisitModel> _visits = [];
  bool _loadingVisits = false;
  String? _error;
  bool _fetched = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadExecs();
  }

  // ── Load executives ───────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _execs = (raw is List ? raw : <dynamic>[]).map((e) => _ExecOption.fromJson(e as Map<String, dynamic>)).toList();
      _loadingExecs = false;
    });
  }

  // ── Load visits ───────────────────────────────────────────────────────────

  Future<void> _loadVisits() async {
    if (_selectedExec == null) return;
    setState(() {
      _loadingVisits = true;
      _error = null;
      _fetched = false;
    });
    final monthStr = DateFormat('yyyy-MM').format(_selectedMonth);
    final res = await ApiService.get(
      UrlApi.reportVisitsVisits,
      queryParams: {
        'user_id': '${_selectedExec!.id}',
        'month': monthStr,
      },
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      setState(() {
        _visits = (raw is List ? raw : <dynamic>[]).map((r) => VisitModel.fromJson(r as Map<String, dynamic>)).toList();
        _loadingVisits = false;
        _fetched = true;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load visits';
        _loadingVisits = false;
        _fetched = true;
      });
    }
  }

  // ── Generate month options ────────────────────────────────────────────────

  List<DateTime> _getMonthOptions() {
    final now = DateTime.now();
    final months = <DateTime>[];
    // 24 months: past 12 + next 12
    for (int i = -12; i <= 12; i++) {
      months.add(DateTime(now.year, now.month + i));
    }
    return months;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              _buildFilterBar(),
              const SizedBox(height: 16),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manage Tour Plans',
          style: AppTypography.title1.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Filter by executive and month to view visits',
          style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Executive dropdown
          Text('Executive',
              style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          _loadingExecs ? const Center(child: CupertinoActivityIndicator(radius: 10)) : _buildExecDropdown(),
          const SizedBox(height: 12),
          // Month + Apply row
          Row(
            children: [
              // Month picker
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Month',
                        style: AppTypography.footnote.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        )),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.inputBorder),
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.systemBackground,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<DateTime>(
                          value: _selectedMonth,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                          items: _getMonthOptions()
                              .map((month) => DropdownMenuItem(
                                    value: month,
                                    child: Text(
                                      DateFormat('MMM yyyy').format(month),
                                      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (month) {
                            if (month != null) {
                              setState(() => _selectedMonth = month);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Apply button
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: GestureDetector(
                    onTap: _selectedExec != null ? _loadVisits : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedExec != null ? AppColors.primary : AppColors.separator,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Apply',
                        style: AppTypography.footnote.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
        color: AppColors.systemBackground,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_ExecOption>(
          value: _selectedExec,
          isExpanded: true,
          hint: Text(
            'Select executive...',
            style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
          ),
          icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          items: _execs
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(e.name,
                            style: AppTypography.footnote.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            )),
                        Text(e.roleName,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textTertiary,
                            )),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: (val) => setState(() => _selectedExec = val),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (!_fetched && !_loadingVisits) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.person_crop_circle, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'Select an executive and month\nthen tap Apply',
              textAlign: TextAlign.center,
              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (_loadingVisits) {
      return const Center(child: CupertinoActivityIndicator(radius: 14));
    }

    if (_error != null) {
      return Center(
        child: Text(_error!, style: AppTypography.footnote.copyWith(color: AppColors.danger)),
      );
    }

    if (_visits.isEmpty) {
      return Center(
        child: Text(
          'No visits found for ${_selectedExec?.name ?? ''} in '
          '${DateFormat('MMM yyyy').format(_selectedMonth)}',
          textAlign: TextAlign.center,
          style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadVisits,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: _visits.length,
        itemBuilder: (_, i) {
          final visit = _visits[i];
          return VisitCard(
            visit: visit,
            onTap: () => context.pushNamed(
              'visitDetail',
              pathParameters: {'visitId': visit.id.toString()},
              extra: visit,
            ),
          );
        },
      ),
    );
  }
}

// ── Executive option model ─────────────────────────────────────────────────────

class _ExecOption {
  final int id;
  final String name;
  final String roleName;

  const _ExecOption({required this.id, required this.name, required this.roleName});

  factory _ExecOption.fromJson(Map<String, dynamic> j) => _ExecOption(
        id: j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? j['full_name'] ?? '').toString(),
        roleName: (j['role_name'] ?? j['role'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _ExecOption && other.id == id;
  @override
  int get hashCode => id.hashCode;
}
