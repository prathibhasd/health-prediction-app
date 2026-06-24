// ignore_for_file: use_build_context_synchronously
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Models
// ─────────────────────────────────────────────────────────────────────────────

class _UserOption {
  final int    id;
  final String name;
  final String role;
  _UserOption({required this.id, required this.name, required this.role});

  factory _UserOption.fromJson(Map<String, dynamic> j) => _UserOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['userName'] ?? j['name'] ?? j['username'] ?? '').toString(),
        role: (j['roleName'] ?? j['role'] ?? '').toString(),
      );
}

class _SummaryRecord {
  final String executiveName;
  final int    totalCollections;
  final int    totalSourcing;
  final double avgCollections;
  final double avgSourcing;

  const _SummaryRecord({
    required this.executiveName,
    required this.totalCollections,
    required this.totalSourcing,
    required this.avgCollections,
    required this.avgSourcing,
  });

  factory _SummaryRecord.fromJson(Map<String, dynamic> j) => _SummaryRecord(
        executiveName:    (j['executiveName'] ?? j['executive_name'] ?? j['name'] ?? '').toString(),
        totalCollections: (j['totalCollections'] ?? j['total_collections'] ?? 0) as int,
        totalSourcing:    (j['totalSourcing']    ?? j['total_sourcing']    ?? 0) as int,
        avgCollections:   ((j['avgCollections']  ?? j['avg_collections']   ?? 0) as num).toDouble(),
        avgSourcing:      ((j['avgSourcing']     ?? j['avg_sourcing']      ?? 0) as num).toDouble(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class PeriodicWorkSummaryPage extends StatefulWidget {
  const PeriodicWorkSummaryPage({super.key});

  @override
  State<PeriodicWorkSummaryPage> createState() => _PeriodicWorkSummaryPageState();
}

class _PeriodicWorkSummaryPageState extends State<PeriodicWorkSummaryPage> {
  // ── Users ─────────────────────────────────────────────────────────────────
  List<_UserOption>       _allUsers      = [];
  final List<_UserOption> _selectedUsers = [];
  bool                    _loadingUsers  = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Summary data ──────────────────────────────────────────────────────────
  List<_SummaryRecord> _records      = [];
  bool                 _loadingData  = false;
  String?              _dataError;
  bool                 _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Validation ────────────────────────────────────────────────────────────
  String? _execError;

  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate   = now;
    _fromDate = now.subtract(const Duration(days: 30));
    _loadUsers();
    _searchCtrl.addListener(() => setState(() => _page = 1));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loadingUsers = true);
    final res = await ApiService.get(UrlApi.users);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _allUsers     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _UserOption.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingUsers = false;
      });
    } else {
      setState(() => _loadingUsers = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _execError = _selectedUsers.isEmpty ? 'Please select at least one executive' : null;
    });
    if (_execError != null) return;

    setState(() {
      _loadingData  = true;
      _dataError    = null;
      _hasSubmitted = true;
      _page         = 1;
    });

    final res = await ApiService.post(
      UrlApi.periodicWorkSummary,
      {
        'userIds':  _selectedUsers.map((u) => u.id).toList(),
        'fromDate': _fmtApi(_fromDate),
        'toDate':   _fmtApi(_toDate),
      },
      auth: true,
    );

    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _records     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _SummaryRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingData = false;
      });
    } else {
      // Treat 404 / "not found" / "no record" API responses as empty data,
      // not as an error — the table will show "No record found" instead.
      final errMsg  = (res['error']?.toString() ?? '').toLowerCase();
      final isNoData = errMsg.contains('not found') ||
          errMsg.contains('no record')              ||
          errMsg.contains('no data')                ||
          errMsg.contains('404');
      setState(() {
        _records     = isNoData ? [] : _records;
        _dataError   = isNoData ? null : (res['error']?.toString() ?? 'Failed to fetch data');
        _loadingData = false;
      });
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  String _fmtApi(DateTime d)     => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
  String _fmtDisplay(DateTime d) => '${_p2(d.day)}/${_p2(d.month)}/${d.year}';
  String _p2(int v)              => v.toString().padLeft(2, '0');

  List<_SummaryRecord> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    if (q.isEmpty) return _records;
    return _records.where((r) => r.executiveName.toLowerCase().contains(q)).toList();
  }

  List<_SummaryRecord> get _paged {
    final f = _filtered;
    final s = (_page - 1) * _pageSize;
    if (s >= f.length) return [];
    return f.skip(s).take(_pageSize).toList();
  }

  int get _totalPages => (_filtered.isEmpty ? 1 : (_filtered.length / _pageSize).ceil());

  // ── Dialogs ───────────────────────────────────────────────────────────────
  void _openExecPicker() async {
    final result = await showDialog<List<_UserOption>>(
      context: context,
      builder: (_) => _ExecPickerDialog(
        allUsers: _allUsers,
        initial:  List.from(_selectedUsers),
      ),
    );
    if (result != null) {
      setState(() {
        _selectedUsers
          ..clear()
          ..addAll(result);
        _execError = null;
      });
    }
  }

  void _openDatePicker() async {
    final result = await showDialog<_DateRange>(
      context: context,
      builder: (_) => _DateRangeDialog(from: _fromDate, to: _toDate),
    );
    if (result != null) {
      setState(() {
        _fromDate = result.from;
        _toDate   = result.to;
      });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildFilterCard(),
              const SizedBox(height: 20),
              _buildTableCard(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Periodic Work Summary',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Executive-wise collection & sourcing summary',
                style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (_hasSubmitted && _records.isNotEmpty)
          _PillButton(
            label: 'Export',
            icon:  CupertinoIcons.arrow_down_circle,
            color: AppColors.textSecondary,
            onTap: _showExportSnackbar,
          ),
      ],
    );
  }

  void _showExportSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export functionality coming soon'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Filter card ───────────────────────────────────────────────────────────
  Widget _buildFilterCard() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters', style: AppTypography.headline.copyWith(color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Executives ─────────────────────────────────────
              Expanded(
                flex: 5,
                child: _LabeledField(
                  label:    'Executives',
                  errorMsg: _execError,
                  child: _ExecFieldTile(
                    selected:    _selectedUsers,
                    isLoading:   _loadingUsers,
                    hasError:    _execError != null,
                    onTap:       _openExecPicker,
                    onRemove:    (u) => setState(() => _selectedUsers.remove(u)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // ── Date range ─────────────────────────────────────
              Expanded(
                flex: 4,
                child: _LabeledField(
                  label: 'Date Range',
                  child: _DateFieldTile(
                    from:    _fmtDisplay(_fromDate),
                    to:      _fmtDisplay(_toDate),
                    onTap:   _openDatePicker,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // ── Submit button ──────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: _PillButton(
                  label:   'Submit',
                  icon:    CupertinoIcons.checkmark_circle_fill,
                  color:   const Color(0xFF1560BD),
                  loading: _loadingData,
                  onTap:   _loadingData ? null : _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────
  Widget _buildTableCard() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Controls row ─────────────────────────────────────
          Row(
            children: [
              Text('Show', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              _EntriesDropdown(
                value:     _pageSize,
                onChanged: (v) => setState(() { _pageSize = v; _page = 1; }),
              ),
              const SizedBox(width: 8),
              Text('entries', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
              const Spacer(),
              SizedBox(
                width: 220,
                child: _SearchBox(controller: _searchCtrl),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Table ─────────────────────────────────────────────
          _SummaryTable(
            records:      _paged,
            pageStart:    (_page - 1) * _pageSize,
            isLoading:    _loadingData,
            error:        _dataError,
            hasSubmitted: _hasSubmitted,
            onRetry:      _submit,
          ),

          // ── Pagination ────────────────────────────────────────
          if (_hasSubmitted && !_loadingData && _dataError == null && _filtered.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PaginationRow(
              page:        _page,
              totalPages:  _totalPages,
              totalItems:  _filtered.length,
              pageSize:    _pageSize,
              onPrev:      _page > 1         ? () => setState(() => _page--) : null,
              onNext:      _page < _totalPages ? () => setState(() => _page++) : null,
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ExecFieldTile
// ─────────────────────────────────────────────────────────────────────────────

class _ExecFieldTile extends StatelessWidget {
  final List<_UserOption>          selected;
  final bool                       isLoading;
  final bool                       hasError;
  final VoidCallback               onTap;
  final ValueChanged<_UserOption>  onRemove;

  const _ExecFieldTile({
    required this.selected,
    required this.isLoading,
    required this.hasError,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasError ? AppColors.danger : AppColors.inputBorder,
            width: 1.2,
          ),
        ),
        child: isLoading
            ? Row(children: [
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Text('Loading executives…', style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary)),
              ])
            : selected.isEmpty
                ? Row(children: [
                    Expanded(child: Text('Tap to select executives', style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary))),
                    const Icon(CupertinoIcons.chevron_down, size: 14, color: AppColors.textTertiary),
                  ])
                : Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ...selected.map((u) => _Chip(
                        label:    u.name,
                        onDelete: () => onRemove(u),
                      )),
                      GestureDetector(
                        onTap: onTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color:        const Color(0xFF1560BD).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFF1560BD).withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(CupertinoIcons.add, size: 13, color: Color(0xFF1560BD)),
                              const SizedBox(width: 4),
                              Text('Add', style: AppTypography.caption.copyWith(color: const Color(0xFF1560BD), fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DateFieldTile
// ─────────────────────────────────────────────────────────────────────────────

class _DateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;

  const _DateFieldTile({required this.from, required this.to, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          border:       Border.all(color: AppColors.inputBorder, width: 1.2),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.calendar, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$from  →  $to',
                style: AppTypography.subheadline.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(CupertinoIcons.chevron_down, size: 13, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ExecPickerDialog
// ─────────────────────────────────────────────────────────────────────────────

class _ExecPickerDialog extends StatefulWidget {
  final List<_UserOption> allUsers;
  final List<_UserOption> initial;
  const _ExecPickerDialog({required this.allUsers, required this.initial});

  @override
  State<_ExecPickerDialog> createState() => _ExecPickerDialogState();
}

class _ExecPickerDialogState extends State<_ExecPickerDialog> {
  late List<_UserOption> _selected;
  String _query = '';
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initial);
    _ctrl     = TextEditingController();
    _ctrl.addListener(() => setState(() => _query = _ctrl.text.toLowerCase()));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  List<_UserOption> get _filtered => widget.allUsers
      .where((u) => u.name.toLowerCase().contains(_query) || u.role.toLowerCase().contains(_query))
      .toList();

  bool _isSelected(_UserOption u) => _selected.any((s) => s.id == u.id);

  void _toggle(_UserOption u) {
    setState(() {
      if (_isSelected(u)) {
        _selected.removeWhere((s) => s.id == u.id);
      } else {
        _selected.add(u);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final allSelected = filtered.isNotEmpty && filtered.every(_isSelected);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 580),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Title bar ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Select Executives',
                        style: AppTypography.title3.copyWith(
                            color:      AppColors.textPrimary,
                            fontWeight: FontWeight.w700)),
                  ),
                  Text('${_selected.length} selected',
                      style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Search ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SearchBox(controller: _ctrl, placeholder: 'Search executives…'),
            ),
            const SizedBox(height: 10),

            // ── Select all ────────────────────────────────────────
            if (filtered.isNotEmpty)
              InkWell(
                onTap: () => setState(() {
                  if (allSelected) {
                    _selected.removeWhere((s) => filtered.any((f) => f.id == s.id));
                  } else {
                    for (final u in filtered) {
                      if (!_isSelected(u)) _selected.add(u);
                    }
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  alignment: Alignment.centerLeft,
                  color: AppColors.tableHeader,
                  child: Row(
                    children: [
                      _CheckBox(checked: allSelected, onChanged: (_) {}),
                      const SizedBox(width: 12),
                      Text('Select All (${filtered.length})',
                          style: AppTypography.footnote.copyWith(
                              color:      AppColors.textSecondary,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),

            // ── List ──────────────────────────────────────────────
            Flexible(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final u = filtered[i];
                  final sel = _isSelected(u);
                  return InkWell(
                    onTap: () => _toggle(u),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: sel ? const Color(0xFF1560BD).withOpacity(0.04) : null,
                        border: Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
                      ),
                      child: Row(
                        children: [
                          _CheckBox(checked: sel, onChanged: (_) => _toggle(u)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name,
                                    style: AppTypography.subheadline.copyWith(
                                        color:      AppColors.textPrimary,
                                        fontWeight: FontWeight.w600)),
                                if (u.role.isNotEmpty)
                                  Text(u.role,
                                      style: AppTypography.caption.copyWith(color: AppColors.textTertiary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Actions ───────────────────────────────────────────
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_selected),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1560BD),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: Text('Apply (${_selected.length})',
                        style: AppTypography.subheadline.copyWith(
                            color:      Colors.white,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DateRangeDialog  (2-month calendar)
// ─────────────────────────────────────────────────────────────────────────────

class _DateRange {
  final DateTime from;
  final DateTime to;
  const _DateRange(this.from, this.to);
}

class _DateRangeDialog extends StatefulWidget {
  final DateTime from;
  final DateTime to;
  const _DateRangeDialog({required this.from, required this.to});

  @override
  State<_DateRangeDialog> createState() => _DateRangeDialogState();
}

class _DateRangeDialogState extends State<_DateRangeDialog> {
  late DateTime _leftMonth;  // first day of left calendar month
  DateTime? _tempFrom;
  DateTime? _tempTo;
  bool _awaitingEnd = false; // true after first click, waiting for end date

  static const _blue  = Color(0xFF1560BD);
  static const _days  = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

  @override
  void initState() {
    super.initState();
    _tempFrom  = DateTime(widget.from.year, widget.from.month, widget.from.day);
    _tempTo    = DateTime(widget.to.year,   widget.to.month,   widget.to.day);
    // Show the from-date month on the left
    _leftMonth = DateTime(_tempFrom!.year, _tempFrom!.month);
  }

  DateTime get _rightMonth => DateTime(_leftMonth.year, _leftMonth.month + 1);

  void _prevMonth() => setState(() => _leftMonth = DateTime(_leftMonth.year, _leftMonth.month - 1));
  void _nextMonth() => setState(() => _leftMonth = DateTime(_leftMonth.year, _leftMonth.month + 1));

  void _selectDay(DateTime d) {
    setState(() {
      if (!_awaitingEnd) {
        // First click: set start, clear end
        _tempFrom  = d;
        _tempTo    = null;
        _awaitingEnd = true;
      } else {
        // Second click
        if (d.isBefore(_tempFrom!)) {
          // Clicked before start → reset start
          _tempFrom    = d;
          _tempTo      = null;
          _awaitingEnd = true;
        } else {
          _tempTo      = d;
          _awaitingEnd = false;
        }
      }
    });
  }

  bool _isStart(DateTime d) =>
      _tempFrom != null && d.year == _tempFrom!.year && d.month == _tempFrom!.month && d.day == _tempFrom!.day;
  bool _isEnd(DateTime d) =>
      _tempTo != null && d.year == _tempTo!.year && d.month == _tempTo!.month && d.day == _tempTo!.day;
  bool _inRange(DateTime d) {
    if (_tempFrom == null || _tempTo == null) return false;
    return d.isAfter(_tempFrom!) && d.isBefore(_tempTo!);
  }

  String _monthLabel(DateTime m) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[m.month - 1]} ${m.year}';
  }

  Widget _buildCalendar(DateTime month) {
    final firstDay   = DateTime(month.year, month.month, 1);
    final daysInMonth= DateTime(month.year, month.month + 1, 0).day;
    final startWd    = firstDay.weekday % 7; // 0 = Sunday

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Day headers
        Row(
          children: _days.map((d) => Expanded(
            child: Center(
              child: Text(d,
                  style: AppTypography.caption.copyWith(
                      color:      AppColors.textTertiary,
                      fontWeight: FontWeight.w600)),
            ),
          )).toList(),
        ),
        const SizedBox(height: 6),
        // Grid
        ...() {
          final cells = <Widget>[];
          int cell = 0;
          List<Widget> row = [];

          // Empty leading cells
          for (int i = 0; i < startWd; i++) {
            row.add(const Expanded(child: SizedBox(height: 36)));
            cell++;
          }

          for (int day = 1; day <= daysInMonth; day++) {
            final d       = DateTime(month.year, month.month, day);
            final isStart = _isStart(d);
            final isEnd   = _isEnd(d);
            final inRng   = _inRange(d);
            final isToday = d.year == DateTime.now().year &&
                            d.month == DateTime.now().month &&
                            d.day   == DateTime.now().day;

            row.add(Expanded(
              child: GestureDetector(
                onTap: () => _selectDay(d),
                child: Container(
                  height: 36,
                  margin: isStart || isEnd
                      ? const EdgeInsets.symmetric(vertical: 2)
                      : inRng ? const EdgeInsets.symmetric(vertical: 3) : EdgeInsets.zero,
                  decoration: BoxDecoration(
                    color: isStart || isEnd
                        ? _blue
                        : inRng
                            ? _blue.withOpacity(0.12)
                            : Colors.transparent,
                    borderRadius: isStart || isEnd
                        ? BorderRadius.circular(10)
                        : inRng ? BorderRadius.circular(4) : null,
                    border: isToday && !isStart && !isEnd
                        ? Border.all(color: _blue.withOpacity(0.5), width: 1)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: AppTypography.footnote.copyWith(
                        color: isStart || isEnd
                            ? Colors.white
                            : isToday
                                ? _blue
                                : AppColors.textPrimary,
                        fontWeight: isStart || isEnd || isToday
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ));
            cell++;

            if (cell % 7 == 0) {
              cells.add(Row(children: row));
              cells.add(const SizedBox(height: 2));
              row = [];
            }
          }

          // Trailing empty cells
          if (row.isNotEmpty) {
            while (row.length < 7) {
              row.add(const Expanded(child: SizedBox(height: 36)));
            }
            cells.add(Row(children: row));
          }

          return cells;
        }(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _tempFrom != null && _tempTo != null;
    String p2(int v)        => v.toString().padLeft(2, '0');
    String fmtD(DateTime? d) => d == null ? '—' : '${p2(d.day)}/${p2(d.month)}/${d.year}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Select Date Range',
                            style: AppTypography.title3.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('${fmtD(_tempFrom)}  →  ${fmtD(_tempTo)}',
                            style: AppTypography.subheadline.copyWith(
                                color:      _blue,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  // Nav arrows
                  _CalNavBtn(icon: CupertinoIcons.chevron_left,  onTap: _prevMonth),
                  const SizedBox(width: 8),
                  _CalNavBtn(icon: CupertinoIcons.chevron_right, onTap: _nextMonth),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 20),

            // ── Two calendars ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left month
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_leftMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        _buildCalendar(_leftMonth),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 260, color: AppColors.separator, margin: const EdgeInsets.symmetric(horizontal: 20)),
                  // Right month
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_rightMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        _buildCalendar(_rightMonth),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Actions ───────────────────────────────────────────
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel',
                        style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: canApply
                        ? () => Navigator.of(context).pop(_DateRange(_tempFrom!, _tempTo!))
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.separator,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: Text('Apply',
                        style: AppTypography.subheadline.copyWith(
                            color:      Colors.white,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SummaryTable
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryTable extends StatelessWidget {
  final List<_SummaryRecord> records;
  final int                  pageStart;
  final bool                 isLoading;
  final String?              error;
  final bool                 hasSubmitted;
  final VoidCallback         onRetry;

  const _SummaryTable({
    required this.records,
    required this.pageStart,
    required this.isLoading,
    required this.error,
    required this.hasSubmitted,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          // ── Header row ────────────────────────────────────────
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              children: [
                _HeaderCell('#',                    flex: 1),
                _HeaderCell('Executive',            flex: 4),
                _HeaderCell('Total Collections',    flex: 3),
                _HeaderCell('Total Sourcing',       flex: 3),
                _HeaderCell('Avg. Collections',     flex: 3),
                _HeaderCell('Avg. Sourcing',        flex: 3),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.separator),

          // ── Body ──────────────────────────────────────────────
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator(color: Color(0xFF1560BD), strokeWidth: 2.5)),
            )
          else if (error != null)
            _StatusMessage(
              icon:  CupertinoIcons.exclamationmark_circle,
              color: AppColors.danger,
              text:  error!,
              action: TextButton(
                onPressed: onRetry,
                child: Text('Retry', style: TextStyle(color: const Color(0xFF1560BD))),
              ),
            )
          else if (!hasSubmitted)
            _StatusMessage(
              icon:  CupertinoIcons.arrow_right_circle,
              color: AppColors.textTertiary,
              text:  'Select executives and date range, then click Submit',
            )
          else if (records.isEmpty)
            _StatusMessage(
              icon:  CupertinoIcons.doc_text,
              color: AppColors.textTertiary,
              text:  'No record found',
            )
          else
            ...records.asMap().entries.map((entry) {
              final i = entry.key;
              final r = entry.value;
              return _DataRow(
                sno:             pageStart + i + 1,
                executive:       r.executiveName,
                totalCollect:    r.totalCollections.toString(),
                totalSource:     r.totalSourcing.toString(),
                avgCollect:      r.avgCollections.toStringAsFixed(1),
                avgSource:       r.avgSourcing.toStringAsFixed(1),
                isEven:          i.isEven,
              );
            }),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small table sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final String label;
  final int    flex;
  const _HeaderCell(this.label, {required this.flex});

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: Text(
          label,
          style: AppTypography.footnote.copyWith(
            color:      AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _DataRow extends StatefulWidget {
  final int    sno;
  final String executive;
  final String totalCollect;
  final String totalSource;
  final String avgCollect;
  final String avgSource;
  final bool   isEven;

  const _DataRow({
    required this.sno,
    required this.executive,
    required this.totalCollect,
    required this.totalSource,
    required this.avgCollect,
    required this.avgSource,
    required this.isEven,
  });

  @override
  State<_DataRow> createState() => _DataRowState();
}

class _DataRowState extends State<_DataRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
        color: _hovered
            ? AppColors.tableRowHover
            : widget.isEven
                ? Colors.white
                : const Color(0xFFFAFCFD),
        child: Row(
          children: [
            _Cell(widget.sno.toString(),    flex: 1),
            _Cell(widget.executive,         flex: 4, bold: true),
            _Cell(widget.totalCollect,      flex: 3),
            _Cell(widget.totalSource,       flex: 3),
            _Cell(widget.avgCollect,        flex: 3),
            _Cell(widget.avgSource,         flex: 3),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final int    flex;
  final bool   bold;
  const _Cell(this.text, {required this.flex, this.bold = false});

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: Text(
          text,
          style: AppTypography.footnote.copyWith(
            color:      bold ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      );
}

class _StatusMessage extends StatelessWidget {
  final IconData   icon;
  final Color      color;
  final String     text;
  final Widget?    action;
  const _StatusMessage({required this.icon, required this.color, required this.text, this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: color.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(text, style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary), textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Pagination
// ─────────────────────────────────────────────────────────────────────────────

class _PaginationRow extends StatelessWidget {
  final int           page;
  final int           totalPages;
  final int           totalItems;
  final int           pageSize;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _PaginationRow({
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final start = (page - 1) * pageSize + 1;
    final end   = (page * pageSize).clamp(0, totalItems);

    return Row(
      children: [
        Text('Showing $start–$end of $totalItems entries',
            style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
        const Spacer(),
        _PageBtn(label: 'Previous', enabled: onPrev != null, onTap: onPrev),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color:        const Color(0xFF1560BD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$page',
              style: AppTypography.footnote.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 6),
        _PageBtn(label: 'Next', enabled: onNext != null, onTap: onNext),
      ],
    );
  }
}

class _PageBtn extends StatelessWidget {
  final String       label;
  final bool         enabled;
  final VoidCallback? onTap;
  const _PageBtn({required this.label, required this.enabled, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color:        enabled ? Colors.white : AppColors.tableHeader,
            borderRadius: BorderRadius.circular(8),
            border:       Border.all(color: AppColors.separator),
          ),
          child: Text(label,
              style: AppTypography.footnote.copyWith(
                  color:      enabled ? AppColors.textPrimary : AppColors.textTertiary,
                  fontWeight: FontWeight.w500)),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Small reusable helpers
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding:    const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(16),
          border:       Border.all(color: AppColors.separator, width: 1),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );
}

class _LabeledField extends StatelessWidget {
  final String  label;
  final String? errorMsg;
  final Widget  child;
  const _LabeledField({required this.label, required this.child, this.errorMsg});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: AppTypography.footnote.copyWith(
                  color:      AppColors.textSecondary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          child,
          if (errorMsg != null) ...[
            const SizedBox(height: 5),
            Text(errorMsg!,
                style: AppTypography.caption.copyWith(color: AppColors.danger)),
          ],
        ],
      );
}

class _PillButton extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final Color        color;
  final bool         loading;
  final VoidCallback? onTap;

  const _PillButton({
    required this.label,
    required this.icon,
    required this.color,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color:        enabled ? color : color.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          boxShadow: enabled
              ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]
              : null,
        ),
        child: loading
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(label,
                      style: AppTypography.subheadline.copyWith(
                          color:      Colors.white,
                          fontWeight: FontWeight.w600)),
                ],
              ),
      ),
    );
  }
}

class _EntriesDropdown extends StatelessWidget {
  final int                 value;
  final ValueChanged<int>   onChanged;

  const _EntriesDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        height:     36,
        padding:    const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: AppColors.inputBorder),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value:        value,
            items:        [10, 25, 50, 100].map((n) => DropdownMenuItem(
              value: n,
              child: Text('$n', style: AppTypography.footnote.copyWith(color: AppColors.textPrimary)),
            )).toList(),
            onChanged:    (v) { if (v != null) onChanged(v); },
            isDense:      true,
            style:        AppTypography.footnote.copyWith(color: AppColors.textPrimary),
            iconSize:     16,
            iconEnabledColor: AppColors.textTertiary,
          ),
        ),
      );
}

class _SearchBox extends StatelessWidget {
  final TextEditingController controller;
  final String                placeholder;

  const _SearchBox({required this.controller, this.placeholder = 'Search…'});

  @override
  Widget build(BuildContext context) => TextField(
        controller:  controller,
        style:       AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
        decoration:  InputDecoration(
          hintText:       placeholder,
          hintStyle:      AppTypography.subheadline.copyWith(color: AppColors.textTertiary),
          prefixIcon:     const Icon(CupertinoIcons.search, size: 16, color: AppColors.textTertiary),
          isDense:        true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          fillColor:      Colors.white,
          filled:         true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: AppColors.inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   BorderSide(color: AppColors.inputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: Color(0xFF1560BD), width: 1.5),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String       label;
  final VoidCallback onDelete;
  const _Chip({required this.label, required this.onDelete});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(left: 10, right: 4, top: 5, bottom: 5),
        decoration: BoxDecoration(
          color:        const Color(0xFF1560BD).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border:       Border.all(color: const Color(0xFF1560BD).withOpacity(0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: AppTypography.caption.copyWith(
                    color:      const Color(0xFF1560BD),
                    fontWeight: FontWeight.w600)),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onDelete,
              child: const Icon(CupertinoIcons.xmark_circle_fill,
                  size: 15, color: Color(0xFF1560BD)),
            ),
          ],
        ),
      );
}

class _CheckBox extends StatelessWidget {
  final bool               checked;
  final ValueChanged<bool> onChanged;
  const _CheckBox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!checked),
        child: Container(
          width:  18, height: 18,
          decoration: BoxDecoration(
            color:        checked ? const Color(0xFF1560BD) : Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: checked ? const Color(0xFF1560BD) : AppColors.inputBorder,
              width: 1.5,
            ),
          ),
          child: checked
              ? const Icon(Icons.check, size: 12, color: Colors.white)
              : null,
        ),
      );
}

class _CalNavBtn extends StatelessWidget {
  final IconData     icon;
  final VoidCallback onTap;
  const _CalNavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width:  32, height: 32,
          decoration: BoxDecoration(
            color:        AppColors.tableHeader,
            borderRadius: BorderRadius.circular(8),
            border:       Border.all(color: AppColors.separator),
          ),
          child: Icon(icon, size: 14, color: AppColors.textSecondary),
        ),
      );
}
