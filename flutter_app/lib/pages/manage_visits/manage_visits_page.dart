import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/network/api_service.dart';
import '../../models/visit_model.dart';
import '../../url_api.dart';
import '../../views/manage_visits/manage_visits_view.dart';

/// State controller for Manage Visits.
/// Owns the visit list, filters, search, calendar state, and selected visit.
/// Loads from dummy data (falls back from API until Phase 5).
class ManageVisitsPage extends StatefulWidget {
  const ManageVisitsPage({super.key});

  @override
  State<ManageVisitsPage> createState() => _ManageVisitsPageState();
}

class _ManageVisitsPageState extends State<ManageVisitsPage> {
  List<VisitModel> _allVisits = [];
  VisitFilterType _filter = VisitFilterType.all;
  String _searchQuery = '';
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  VisitModel? _selectedVisit;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  // ── Data loading ────────────────────────────────────────────────

  Future<void> _loadVisits() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = await ApiService.get(UrlApi.reportVisitsVisits);

    if (!mounted) return;

    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _allVisits = rows
            .map((r) => VisitModel.fromJson(r as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load visits';
        _isLoading = false;
      });
    }
  }

  // ── Computed properties ─────────────────────────────────────────

  List<VisitModel> get _filteredVisits {
    var list = _allVisits;

    // Type filter
    if (_filter != VisitFilterType.all) {
      final typeMap = {
        VisitFilterType.collection:  VisitType.collection,
        VisitFilterType.sourcing:    VisitType.sourcing,
        VisitFilterType.replacement: VisitType.replacement,
        VisitFilterType.emergency:   VisitType.emergency,
      };
      list = list
          .where((v) => v.visitType == typeMap[_filter])
          .toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where((v) =>
              v.bloodBankName.toLowerCase().contains(q) ||
              v.city.toLowerCase().contains(q) ||
              v.purpose.toLowerCase().contains(q))
          .toList();
    }

    // Sort newest first
    list.sort((a, b) => b.visitDate.compareTo(a.visitDate));
    return list;
  }

  List<VisitModel> get _dayVisits {
    if (_selectedDay == null) return [];
    return _allVisits
        .where((v) => isSameDay(v.visitDate, _selectedDay!))
        .toList();
  }

  // ── Handlers ────────────────────────────────────────────────────

  void _onFilterChanged(VisitFilterType f) =>
      setState(() => _filter = f);

  void _onSearchChanged(String q) =>
      setState(() => _searchQuery = q);

  void _onDaySelected(DateTime selected, DateTime focused) {
    setState(() {
      _selectedDay = selected;
      _focusedDay = focused;
    });
  }

  void _onPageChanged(DateTime focused) =>
      setState(() => _focusedDay = focused);

  void _onVisitSelected(VisitModel? visit) =>
      setState(() => _selectedVisit = visit);

  // ── Build ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ManageVisitsView(
      visits: _filteredVisits,
      allVisits: _allVisits,
      dayVisits: _dayVisits,
      filter: _filter,
      searchQuery: _searchQuery,
      focusedDay: _focusedDay,
      selectedDay: _selectedDay,
      selectedVisit: _selectedVisit,
      isLoading: _isLoading,
      error: _error,
      onFilterChanged: _onFilterChanged,
      onSearchChanged: _onSearchChanged,
      onDaySelected: _onDaySelected,
      onPageChanged: _onPageChanged,
      onVisitSelected: _onVisitSelected,
      onRefresh: _loadVisits,
    );
  }
}
