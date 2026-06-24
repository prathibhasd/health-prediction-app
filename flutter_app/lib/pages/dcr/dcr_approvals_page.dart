// Phase 7 — DCR Approvals | Manager workflow
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../models/dcr_model.dart';
import '../../url_api.dart';
import '../../views/dcr/dcr_approvals_view.dart';

/// State owner for the DCR Approvals feature (Phase 7).
/// Owns list state, counts, pagination, selected submission, and action state.
class DcrApprovalsPage extends StatefulWidget {
  const DcrApprovalsPage({super.key});

  @override
  State<DcrApprovalsPage> createState() => _DcrApprovalsPageState();
}

class _DcrApprovalsPageState extends State<DcrApprovalsPage> {
  // ── Filter state ─────────────────────────────────────────────────
  String?  _statusFilter;           // null = all
  String   _dateFrom = DateFormat('yyyy-MM-dd').format(
    DateTime(DateTime.now().year, DateTime.now().month, 1));
  String   _dateTo   = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String   _search   = '';

  // ── Data ─────────────────────────────────────────────────────────
  List<DcrSubmission> _submissions = [];
  DcrCounts           _counts      = DcrCounts.zero;
  int                 _page        = 1;
  int                 _totalPages  = 1;
  bool                _hasMore     = false;

  // ── Selection ────────────────────────────────────────────────────
  DcrSubmission?      _selected;       // for web panel / tablet detail
  final Set<int>      _checkedIds = {}; // for web bulk select

  // ── Loading ──────────────────────────────────────────────────────
  bool    _isLoading  = false;
  bool    _isLoadMore = false;
  String? _error;

  // ── Action state ─────────────────────────────────────────────────
  bool    _isActing   = false; // approve/reject in progress
  bool    _isBulking  = false; // bulk approve in progress

  // ── Role ─────────────────────────────────────────────────────────
  int     _roleId = 8; // default field agent; loaded from prefs

  // ── Reject remarks controller ─────────────────────────────────────
  final TextEditingController _remarksCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRoleAndData();
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  // ── Initialise ───────────────────────────────────────────────────

  Future<void> _loadRoleAndData() async {
    final prefs   = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    int roleId = 8;
    if (userStr != null) {
      final user = jsonDecode(userStr) as Map<String, dynamic>;
      roleId = int.tryParse(
        (user['roleId'] ?? user['role_id'] ?? user['role'] ?? 8).toString(),
      ) ?? 8;
    }
    if (mounted) setState(() => _roleId = roleId);
    await _loadSubmissions(reset: true);
  }

  // Roles: 1=SuperAdmin, 2=CompanyAdmin, 6=RBE, 18=Supervisor, 19=AsstManager
  bool get isManager      => [1, 2, 6, 18, 19].contains(_roleId);
  bool get isManagerLevel => [1, 6, 18, 19].contains(_roleId);   // can do level-1
  bool get isCaLevel      => _roleId == 1 || _roleId == 2;    // can do level-2

  // ── Data loading ─────────────────────────────────────────────────

  Future<void> _loadSubmissions({bool reset = false}) async {
    if (_isLoading) return;

    if (reset) {
      setState(() { _page = 1; _submissions = []; });
    }

    setState(() { _isLoading = true; _error = null; });

    final params = <String, String>{
      'page':     '$_page',
      'limit':    '20',
      'dateFrom': _dateFrom,
      'dateTo':   _dateTo,
    };
    if (_statusFilter != null) params['status'] = _statusFilter!;
    if (_search.isNotEmpty)    params['search'] = _search;

    final res = await ApiService.get(UrlApi.dcrApprovals, queryParams: params);
    if (!mounted) return;

    if (res['success'] == true) {
      final data  = res['data'] as Map<String, dynamic>;
      final rawRows = (data['submissions'] as List<dynamic>? ?? [])
          .map((r) => DcrSubmission.fromJson(r as Map<String, dynamic>))
          .toList();
      
      final rows = _groupSubmissions(rawRows);
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

      setState(() {
        if (reset) {
          _submissions = rows;
        } else {
          // If merging with existing, we might need more complex merging, 
          // but for now let's just append and group again.
          _submissions = _groupSubmissions([..._submissions, ...rows]);
        }
        _counts     = DcrCounts.fromJson(data['counts'] as Map<String, dynamic>? ?? {});
        _totalPages = int.tryParse(pagination['pages']?.toString() ?? '1') ?? 1;
        _hasMore    = _page < _totalPages;
        _isLoading  = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load DCRs';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadMore || !_hasMore) return;
    setState(() { _isLoadMore = true; _page++; });
    await _loadSubmissions();
    if (mounted) setState(() => _isLoadMore = false);
  }

  /// Fetches the latest data for a single DCR and updates it in-place in the
  /// list (no full reload, so the item stays visible regardless of filter).
  Future<void> _refreshSingle(int id) async {
    final res = await ApiService.get(UrlApi.dcrApproval(id));
    if (!mounted) return;
    if (res['success'] == true) {
      final updated = DcrSubmission.fromJson(res['data'] as Map<String, dynamic>);
      setState(() {
        _submissions = _submissions.map((s) => s.id == id ? updated : s).toList();
        if (_selected?.id == id) _selected = updated;
      });
      _refreshCounts();
    }
  }

  // ── Actions ──────────────────────────────────────────────────────

  /// Routes to the correct approval level based on the current user's role.
  Future<void> _approveDcr(int id) async {
    final sub = _submissions.firstWhere((s) => s.id == id, orElse: () => _submissions.first);
    final ids = sub.groupedIds.isNotEmpty ? sub.groupedIds : [id];

    setState(() => _isActing = true);
    bool allSuccess = true;
    String? lastError;

    for (final targetId in ids) {
      final Map<String, dynamic> res;
      if (isCaLevel) {
        res = await ApiService.dcrCaApprove(targetId);
      } else if (isManagerLevel) {
        res = await ApiService.dcrManagerApprove(targetId);
      } else {
        res = await ApiService.put(UrlApi.dcrApprove(targetId), {});
      }
      if (res['success'] != true) {
        allSuccess = false;
        lastError = res['error']?.toString();
      }
    }

    if (!mounted) return;
    setState(() => _isActing = false);

    if (allSuccess) {
      await _refreshSingle(id);
      _checkedIds.remove(id);
    } else {
      _showError(lastError ?? 'Failed to approve some reports');
      await _refreshSingle(id);
    }
  }

  /// Routes to the correct rejection level based on role.
  Future<void> _rejectDcr(int id, String remarks) async {
    if (remarks.trim().isEmpty) { _showError('Rejection remarks are required.'); return; }
    final sub = _submissions.firstWhere((s) => s.id == id, orElse: () => _submissions.first);
    final ids = sub.groupedIds.isNotEmpty ? sub.groupedIds : [id];

    setState(() => _isActing = true);
    bool allSuccess = true;
    String? lastError;

    for (final targetId in ids) {
      final Map<String, dynamic> res;
      if (isCaLevel) {
        res = await ApiService.dcrCaReject(targetId, remarks.trim());
      } else if (isManagerLevel) {
        res = await ApiService.dcrManagerReject(targetId, remarks.trim());
      } else {
        res = await ApiService.put(UrlApi.dcrReject(targetId), {'remarks': remarks.trim()});
      }
      if (res['success'] != true) {
        allSuccess = false;
        lastError = res['error']?.toString();
      }
    }

    if (!mounted) return;
    setState(() => _isActing = false);

    if (allSuccess) {
      _remarksCtrl.clear();
      await _refreshSingle(id);
      _checkedIds.remove(id);
    } else {
      _showError(lastError ?? 'Failed to reject some reports');
      await _refreshSingle(id);
    }
  }

  // ── Two-level approval actions ────────────────────────────────────

  Future<void> _managerApprove(int id, {String? remarks}) async {
    setState(() => _isActing = true);
    final res = await ApiService.dcrManagerApprove(id, remarks: remarks);
    if (!mounted) return;
    setState(() => _isActing = false);
    if (res['success'] == true) {
      await _refreshSingle(id);
    } else {
      _showError(res['error']?.toString() ?? 'Failed manager approval');
    }
  }

  Future<void> _managerReject(int id, String remarks) async {
    if (remarks.trim().isEmpty) { _showError('Remarks required.'); return; }
    setState(() => _isActing = true);
    final res = await ApiService.dcrManagerReject(id, remarks.trim());
    if (!mounted) return;
    setState(() => _isActing = false);
    if (res['success'] == true) {
      await _refreshSingle(id);
    } else {
      _showError(res['error']?.toString() ?? 'Failed manager rejection');
    }
  }

  Future<void> _caApprove(int id, {String? remarks}) async {
    setState(() => _isActing = true);
    final res = await ApiService.dcrCaApprove(id, remarks: remarks);
    if (!mounted) return;
    setState(() => _isActing = false);
    if (res['success'] == true) {
      await _refreshSingle(id);
    } else {
      _showError(res['error']?.toString() ?? 'Failed CA approval');
    }
  }

  Future<void> _caReject(int id, String remarks) async {
    if (remarks.trim().isEmpty) { _showError('Remarks required.'); return; }
    setState(() => _isActing = true);
    final res = await ApiService.dcrCaReject(id, remarks.trim());
    if (!mounted) return;
    setState(() => _isActing = false);
    if (res['success'] == true) {
      await _refreshSingle(id);
    } else {
      _showError(res['error']?.toString() ?? 'Failed CA rejection');
    }
  }

  Future<void> _bulkApprove() async {
    if (_checkedIds.isEmpty) return;
    final ids = _checkedIds.toList();
    setState(() => _isBulking = true);

    final res = await ApiService.put(UrlApi.dcrBulkApprove, {'ids': ids});
    if (!mounted) return;

    setState(() => _isBulking = false);

    if (res['success'] == true) {
      for (final id in ids) {
        _updateLocalStatus(id, DcrStatus.approved);
      }
      setState(() => _checkedIds.clear());
      _refreshCounts();
      _showToast('${res['approved']} DCR(s) approved');
    } else {
      _showError(res['error']?.toString() ?? 'Bulk approve failed');
    }
  }

  void _updateLocalStatus(int id, DcrStatus newStatus) {
    setState(() {
      _submissions = _submissions.map((s) {
        if (s.id == id) return s.copyWith(status: newStatus);
        return s;
      }).toList();
      if (_selected?.id == id) {
        _selected = _selected!.copyWith(status: newStatus);
      }
    });
  }

  void _refreshCounts() {
    // Re-derive counts from local list (optimistic, avoids extra API call)
    final all      = _submissions.length;
    final pending  = _submissions.where((s) => s.status == DcrStatus.pending).length;
    final approved = _submissions.where((s) => s.status == DcrStatus.approved).length;
    final rejected = _submissions.where((s) => s.status == DcrStatus.rejected).length;
    setState(() {
      _counts = DcrCounts(
        all: all, pending: pending, approved: approved, rejected: rejected,
      );
    });
  }

  List<DcrSubmission> _groupSubmissions(List<DcrSubmission> subs) {
    final Map<String, DcrSubmission> grouped = {};
    for (final s in subs) {
      final date = s.visitDate ?? s.submissionDate;
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final key = '${s.agentId}_$dateKey';

      if (grouped.containsKey(key)) {
        final existing = grouped[key]!;
        final mergedVisits = [...existing.visits, ...s.visits];
        final mergedDocs   = [...existing.documents, ...s.documents];
        final mergedIds    = [...existing.groupedIds];
        if (!mergedIds.contains(existing.id)) mergedIds.add(existing.id);
        if (!mergedIds.contains(s.id))        mergedIds.add(s.id);

        grouped[key] = existing.copyWith(
          visits:         mergedVisits,
          documents:      mergedDocs,
          groupedIds:     mergedIds,
          bloodBankCount: mergedVisits.where((v) => v.visitType == 'blood_bank').length,
          totalVisits:    mergedVisits.length,
        );
      } else {
        grouped[key] = s;
      }
    }
    return grouped.values.toList();
  }

  // ── Navigation ───────────────────────────────────────────────────

  Future<void> _onMobileCardTap(DcrSubmission dcr) async {
    final updated = await context.pushNamed<DcrSubmission>(
      'dcrVisitDetails',
      pathParameters: {'dcrId': dcr.id.toString()},
      extra: {'dcr': dcr, 'roleId': _roleId},
    );
    if (!mounted) return;
    // Optimistic swap if detail page auto-popped with the refreshed DCR.
    if (updated != null) _swapSubmission(updated);
    // Always confirm from API to handle edge cases (manual back, etc.).
    await _refreshSingle(dcr.id);
  }

  Future<void> _onWebRowTap(DcrSubmission dcr) async {
    final updated = await context.pushNamed<DcrSubmission>(
      'dcrVisitDetails',
      pathParameters: {'dcrId': dcr.id.toString()},
      extra: {'dcr': dcr, 'roleId': _roleId},
    );
    if (!mounted) return;
    if (updated != null) _swapSubmission(updated);
    await _refreshSingle(dcr.id);
  }

  Future<void> _onTabletRowTap(DcrSubmission dcr) async {
    final updated = await context.pushNamed<DcrSubmission>(
      'dcrVisitDetails',
      pathParameters: {'dcrId': dcr.id.toString()},
      extra: {'dcr': dcr, 'roleId': _roleId},
    );
    if (!mounted) return;
    if (updated != null) _swapSubmission(updated);
    await _refreshSingle(dcr.id);
  }

  /// Replace a single item in the list without touching any other item.
  void _swapSubmission(DcrSubmission updated) {
    setState(() {
      _submissions = _submissions
          .map((s) => s.id == updated.id ? updated : s)
          .toList();
      if (_selected?.id == updated.id) _selected = updated;
    });
    _refreshCounts();
  }

  // ── UI helpers ───────────────────────────────────────────────────

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child:     const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _showToast(String msg) {
    // Simple overlay toast using ScaffoldMessenger or CupertinoAlertDialog.
    // Keeping it consistent with Phase 6 pattern (Cupertino dialog).
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child:     const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DcrApprovalsView(
      submissions:       _submissions,
      counts:            _counts,
      statusFilter:      _statusFilter,
      dateFrom:          _dateFrom,
      dateTo:            _dateTo,
      search:            _search,
      selected:          _selected,
      checkedIds:        _checkedIds,
      isLoading:         _isLoading,
      isLoadMore:        _isLoadMore,
      isActing:          _isActing,
      isBulking:         _isBulking,
      hasMore:           _hasMore,
      error:             _error,
      isManager:         isManager,
      remarksCtrl:       _remarksCtrl,
      onStatusChanged:   (s) {
        setState(() {
          _statusFilter = s;
          _selected     = null;
          _checkedIds.clear();
        });
        _loadSubmissions(reset: true);
      },
      onDateFromChanged: (d) {
        setState(() => _dateFrom = d);
        _loadSubmissions(reset: true);
      },
      onDateToChanged:   (d) {
        setState(() => _dateTo = d);
        _loadSubmissions(reset: true);
      },
      onSearchChanged:   (q) {
        setState(() => _search = q);
        _loadSubmissions(reset: true);
      },
      onMobileCardTap:   _onMobileCardTap,
      onWebRowTap:       _onWebRowTap,
      onTabletRowTap:    _onTabletRowTap,
      onClosePanel:      () => setState(() => _selected = null),
      onCheckToggle:     (id, checked) {
        setState(() {
          if (checked) {
            _checkedIds.add(id);
          } else {
            _checkedIds.remove(id);
          }
        });
      },
      onClearChecked:    () => setState(() => _checkedIds.clear()),
      onApprove:         _approveDcr,
      onReject:          _rejectDcr,
      onBulkApprove:     _bulkApprove,
      onLoadMore:        _loadMore,
      onRefresh:         () => _loadSubmissions(reset: true),
    );
  }
}
