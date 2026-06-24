import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// T&E Policy Configuration Engine
// Accessible by role 1 (Super Admin) and role 2 (Company Admin).
// Adapts layout for Mobile / Tablet / Web via LayoutBuilder.
// ─────────────────────────────────────────────────────────────────────────────

class TePolicyPage extends StatefulWidget {
  const TePolicyPage({super.key});

  @override
  State<TePolicyPage> createState() => _TePolicyPageState();
}

class _TePolicyPageState extends State<TePolicyPage>
    with SingleTickerProviderStateMixin {
  // ── Tab controller ──────────────────────────────────────────────────────────
  late TabController _tabController;

  static const _tabs = [
    'Overview',
    'Designations',
    'Allowances',
    'Lodging & Boarding',
    'Transport',
    'Approval Flow',
    'Expense Types',
    'Submission',
    'Audit Log',
  ];

  // ── State ───────────────────────────────────────────────────────────────────
  bool    _loading       = true;
  bool    _activating    = false;
  bool    _initializing  = false;
  String? _error;
  String? _successMsg;

  int?    _companyId;

  Map<String, dynamic>? _version;
  Map<String, dynamic>? _companyProfile;
  List<dynamic> _designations      = [];
  List<dynamic> _allowanceRules    = [];
  List<dynamic> _lodgingRules      = [];
  List<dynamic> _boardingRules     = [];
  List<dynamic> _transportRules    = [];
  List<dynamic> _approvalWorkflows = [];
  List<dynamic> _expenseTypes      = [];
  List<dynamic> _submissionRules   = [];
  List<dynamic> _auditLog          = [];
  int           _auditTotal        = 0;

  List<dynamic> _allVersions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _init();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Initialise ──────────────────────────────────────────────────────────────
  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson != null) {
      final user = jsonDecode(userJson) as Map<String, dynamic>;
      _companyId = (user['companyId'] ?? user['company_id']) as int?;
    }
    await _loadConfig();
  }

  Future<void> _loadConfig() async {
    if (_companyId == null) {
      setState(() { _loading = false; _error = 'Your account has no company assigned.'; });
      return;
    }
    setState(() { _loading = true; _error = null; });

    final res = await ApiService.get(UrlApi.policyConfig(_companyId!));
    if (!mounted) return;

    if (res['success'] == true) {
      final d = res['data'] as Map<String, dynamic>;
      setState(() {
        _version           = d['version']             as Map<String, dynamic>?;
        _companyProfile    = d['companyProfile']      as Map<String, dynamic>?;
        _designations      = (d['designations']       as List?) ?? [];
        _allowanceRules    = (d['allowanceRules']     as List?) ?? [];
        _lodgingRules      = (d['lodgingRules']       as List?) ?? [];
        _boardingRules     = (d['boardingRules']      as List?) ?? [];
        _transportRules    = (d['transportRules']     as List?) ?? [];
        _approvalWorkflows = (d['approvalWorkflows']  as List?) ?? [];
        _expenseTypes      = (d['expenseTypes']       as List?) ?? [];
        _submissionRules   = (d['submissionRules']    as List?) ?? [];
        _loading           = false;
      });
      _loadVersions();
      _loadAudit();
    } else {
      // 404 → no policy yet; offer to create
      final errMsg = res['error']?.toString() ?? '';
      if (errMsg.contains('No policy')) {
        setState(() { _version = null; _loading = false; });
      } else {
        setState(() { _loading = false; _error = errMsg.isNotEmpty ? errMsg : 'Failed to load policy'; });
      }
    }
  }

  Future<void> _loadVersions() async {
    if (_companyId == null) return;
    final res = await ApiService.get(UrlApi.policyVersions(_companyId!));
    if (!mounted || res['success'] != true) return;
    setState(() => _allVersions = (res['data'] as List?) ?? []);
  }

  Future<void> _loadAudit() async {
    if (_companyId == null) return;
    final res = await ApiService.get(UrlApi.policyAudit(_companyId!),
        queryParams: {'limit': '20', 'page': '1'});
    if (!mounted || res['success'] != true) return;
    setState(() {
      _auditLog   = (res['data'] as List?) ?? [];
      _auditTotal = (res['pagination'] as Map<String, dynamic>?)?['total'] as int? ?? 0;
    });
  }

  // ── Create initial draft ────────────────────────────────────────────────────
  Future<void> _createPolicy() async {
    if (_companyId == null) return;
    setState(() { _initializing = true; _error = null; });
    final res = await ApiService.post(UrlApi.policyCreate, {
      'company_id': _companyId,
      'policy_name': 'Default T&E Policy',
    }, auth: true);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() { _successMsg = 'Policy draft v1 created successfully.'; _initializing = false; });
      await _loadConfig();
    } else {
      setState(() { _error = res['error']?.toString() ?? 'Failed to create policy'; _initializing = false; });
    }
  }

  // ── Activate draft ──────────────────────────────────────────────────────────
  Future<void> _activatePolicy() async {
    if (_companyId == null || _version == null) return;
    final confirmed = await _showConfirmDialog(
      title:   'Activate Policy',
      message: 'Activating v${_version!['version_number']} will make it the live policy '
               'for all users. The current active version (if any) will be archived.\n\n'
               'Once activated, this version is immutable — future edits will create a new draft.',
      action:  'Activate',
    );
    if (confirmed != true) return;

    setState(() { _activating = true; _error = null; });
    final res = await ApiService.post(UrlApi.policyActivate(_companyId!), {
      'reason': 'Admin activation',
    }, auth: true);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() { _successMsg = 'Policy activated successfully.'; _activating = false; });
      await _loadConfig();
    } else {
      setState(() { _error = res['error']?.toString() ?? 'Activation failed'; _activating = false; });
    }
  }

  // ── Save a section ──────────────────────────────────────────────────────────
  Future<void> _saveSection(String section, dynamic data, {String? reason}) async {
    if (_companyId == null) return;
    final res = await ApiService.put(UrlApi.policyConfigUpdate(_companyId!), {
      'section': section,
      'data':    data,
      'reason':  reason ?? 'Admin config update',
    }, auth: true);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _successMsg = "Section '$section' saved.");
      await _loadConfig();
    } else {
      setState(() => _error = res['error']?.toString() ?? 'Save failed');
    }
  }

  // ── Dialogs ─────────────────────────────────────────────────────────────────
  Future<bool?> _showConfirmDialog({
    required String title,
    required String message,
    required String action,
  }) =>
      showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title:   Text(title),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(action),
            ),
          ],
        ),
      );

  // ─────────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(),
            if (_successMsg != null) _buildBanner(_successMsg!, isError: false),
            if (_error     != null) _buildBanner(_error!,      isError: true),
            _buildTabBar(),
            Expanded(child: _loading ? _buildLoading() : _buildTabView()),
          ],
        ),
      ),
    );
  }

  // ── Top bar ─────────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    final status = _version?['status'] as String? ?? 'none';
    final vNum   = _version?['version_number'] as int?;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('T&E Policy Configuration',
                    style: AppTypography.title1.copyWith(
                        color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Row(children: [
                  _StatusChip(status: status),
                  if (vNum != null) ...[
                    const SizedBox(width: 8),
                    Text('Version $vNum',
                        style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                  ],
                ]),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildActionButton(status),
        ],
      ),
    );
  }

  Widget _buildActionButton(String status) {
    if (_version == null) {
      return _PrimaryButton(
        label:     'Initialize Policy',
        icon:      CupertinoIcons.plus_circle_fill,
        color:     AppColors.primary,
        loading:   _initializing,
        onPressed: _createPolicy,
      );
    }
    if (status == 'draft') {
      return _PrimaryButton(
        label:     'Activate',
        icon:      CupertinoIcons.checkmark_seal_fill,
        color:     AppColors.success,
        loading:   _activating,
        onPressed: _activatePolicy,
      );
    }
    if (status == 'active') {
      return _PrimaryButton(
        label:     'New Draft',
        icon:      CupertinoIcons.pencil_circle_fill,
        color:     AppColors.primary,
        loading:   false,
        onPressed: () => _saveSection('company_profile', _companyProfile ?? {}, reason: 'Forking active to draft'),
      );
    }
    return const SizedBox.shrink();
  }

  // ── Tab bar ─────────────────────────────────────────────────────────────────
  Widget _buildTabBar() => SizedBox(
        height: 40,
        child: TabBar(
          controller:     _tabController,
          isScrollable:   true,
          tabAlignment:   TabAlignment.start,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          labelColor:      AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      );

  // ── Tab view ────────────────────────────────────────────────────────────────
  Widget _buildTabView() {
    if (_version == null) return _buildNoPolicyState();
    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab(),
        _buildSimpleListTab('Designations', _designations, _buildDesignationRow,
            onAdd: _showAddDesignationDialog),
        _buildSimpleListTab('Allowance Rules', _allowanceRules, _buildAllowanceRow),
        _buildLodgingBoardingTab(),
        _buildSimpleListTab('Transport Rules', _transportRules, _buildTransportRow),
        _buildSimpleListTab('Approval Workflows', _approvalWorkflows, _buildApprovalRow,
            onAdd: _showAddWorkflowDialog),
        _buildSimpleListTab('Expense Types', _expenseTypes, _buildExpenseTypeRow,
            onAdd: _showAddExpenseTypeDialog),
        _buildSimpleListTab('Submission Rules', _submissionRules, _buildSubmissionRow),
        _buildAuditTab(),
      ],
    );
  }

  // ── No policy state ─────────────────────────────────────────────────────────
  Widget _buildNoPolicyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(CupertinoIcons.doc_text, size: 36, color: AppColors.primary),
              ),
              const SizedBox(height: 24),
              Text('No Policy Configured',
                  style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Click "Initialize Policy" to create your first T&E policy draft.',
                  style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  // ── Overview tab ─────────────────────────────────────────────────────────────
  Widget _buildOverviewTab() {
    final cp = _companyProfile;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Version history card
          _SectionCard(
            title: 'Policy Versions',
            child: _allVersions.isEmpty
                ? const _EmptyRow(label: 'No versions yet')
                : Column(
                    children: _allVersions.map((v) {
                      final vMap = v as Map<String, dynamic>;
                      return _VersionRow(version: vMap);
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 20),
          // Company profile card
          _SectionCard(
            title: 'Company T&E Profile',
            trailing: _version?['status'] == 'draft'
                ? _SmallEditButton(onTap: _showEditCompanyProfileDialog)
                : null,
            child: cp == null
                ? const _EmptyRow(label: 'No profile configured')
                : Column(children: [
                    _InfoRow(label: 'Currency',             value: cp['currency']?.toString()             ?? 'INR'),
                    _InfoRow(label: 'Fiscal Year Start',    value: 'Month ${cp['fiscal_year_start_month']}'),
                    _InfoRow(label: 'Receipt Required >',   value: '₹${cp['receipt_required_above']}'),
                    _InfoRow(label: 'Max Claim Period',     value: '${cp['max_claim_period_days']} days'),
                    _InfoRow(label: 'Auto-Approve Below',   value: '₹${cp['auto_approve_below']}'),
                    _InfoRow(label: 'Advance Requests',     value: cp['advance_request_allowed'] == true ? 'Allowed' : 'Not allowed'),
                  ]),
          ),
          const SizedBox(height: 20),
          // Quick stats row
          Row(children: [
            _StatBox(label: 'Designations',   value: '${_designations.length}',      color: AppColors.primary),
            const SizedBox(width: 12),
            _StatBox(label: 'Expense Types',  value: '${_expenseTypes.length}',      color: AppColors.indigo),
            const SizedBox(width: 12),
            _StatBox(label: 'Approval Levels',value: '${_approvalWorkflows.length}', color: AppColors.success),
          ]),
        ],
      ),
    );
  }

  // ── Lodging & Boarding combined tab ─────────────────────────────────────────
  Widget _buildLodgingBoardingTab() => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionCard(
              title: 'Lodging Rules',
              child: _lodgingRules.isEmpty
                  ? const _EmptyRow(label: 'No lodging rules configured')
                  : Column(children: _lodgingRules.map((r) => _buildLodgingRow(r as Map<String, dynamic>)).toList()),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              title: 'Boarding / Meal Rules',
              child: _boardingRules.isEmpty
                  ? const _EmptyRow(label: 'No boarding rules configured')
                  : Column(children: _boardingRules.map((r) => _buildBoardingRow(r as Map<String, dynamic>)).toList()),
            ),
          ],
        ),
      );

  // ── Audit log tab ────────────────────────────────────────────────────────────
  Widget _buildAuditTab() => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Recent Changes ($_auditTotal total)',
                    style: AppTypography.footnote.copyWith(
                        color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                const Spacer(),
                GestureDetector(
                  onTap: _loadAudit,
                  child: const Icon(CupertinoIcons.refresh, size: 18, color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._auditLog.map((log) => _AuditRow(log: log as Map<String, dynamic>)),
            if (_auditLog.isEmpty) const _EmptyRow(label: 'No audit entries yet'),
          ],
        ),
      );

  // ── Generic list tab ─────────────────────────────────────────────────────────
  Widget _buildSimpleListTab(
    String title,
    List<dynamic> items,
    Widget Function(Map<String, dynamic>) rowBuilder, {
    VoidCallback? onAdd,
  }) =>
      SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: _SectionCard(
          title: title,
          trailing: onAdd != null && _version?['status'] == 'draft'
              ? _SmallEditButton(icon: CupertinoIcons.plus, onTap: onAdd)
              : null,
          child: items.isEmpty
              ? const _EmptyRow(label: 'No items configured')
              : Column(
                  children: items
                      .map((i) => rowBuilder(i as Map<String, dynamic>))
                      .toList(),
                ),
        ),
      );

  // ── Row builders ─────────────────────────────────────────────────────────────
  Widget _buildDesignationRow(Map<String, dynamic> d) => _ListRow(
        icon: CupertinoIcons.person_fill,
        title: d['name']?.toString() ?? '',
        subtitle: 'Code: ${d['code']} · Grade ${d['grade_level']}',
        trailing: d['is_active'] == true ? 'Active' : 'Inactive',
        trailingColor: d['is_active'] == true ? AppColors.success : AppColors.textTertiary,
      );

  Widget _buildAllowanceRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.money_dollar_circle,
        title: 'DA ₹${r['da_per_day']}/day · Half ₹${r['da_half_day']}',
        subtitle: r['city_class'] != null
            ? 'City class: ${r['city_class']}'
            : 'Zone ID: ${r['zone_id'] ?? "All"}',
        trailing: 'Incl. ₹${r['incidental_per_day']}',
      );

  Widget _buildLodgingRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.bed_double_fill,
        title: '₹${r['max_per_night']}/night · ${r['city_class']}',
        subtitle: '${r['receipt_required'] == true ? 'Receipt required' : 'No receipt needed'}'
                  ' · GST ${r['gst_claimable'] == true ? 'claimable' : 'not claimable'}',
      );

  Widget _buildBoardingRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.cart_fill,
        title: '${_mealLabel(r['meal_type'])} · ₹${r['max_amount']}',
        subtitle: r['receipt_required'] == true ? 'Receipt required' : 'No receipt needed',
      );

  Widget _buildTransportRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.car_fill,
        title: _modeLabel(r['transport_mode']),
        subtitle: r['rate_per_km'] != null
            ? '₹${r['rate_per_km']}/km'
            : r['max_per_trip'] != null
                ? 'Max ₹${r['max_per_trip']}/trip'
                : r['entitle_class'] ?? '',
        trailing: r['is_active'] == true ? 'Active' : 'Inactive',
        trailingColor: r['is_active'] == true ? AppColors.success : AppColors.textTertiary,
      );

  Widget _buildApprovalRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.checkmark_shield_fill,
        title: 'Level ${r['level']} · ${r['workflow_name']}',
        subtitle: '₹${r['amount_from']} – ${r['amount_to'] ?? '∞'}',
        trailing: r['auto_approve'] == true ? 'Auto' : (r['approver_role_name'] ?? 'Manual'),
        trailingColor: r['auto_approve'] == true ? AppColors.warning : AppColors.primary,
      );

  Widget _buildExpenseTypeRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.tag_fill,
        title: r['name']?.toString() ?? '',
        subtitle: 'Code: ${r['code']}${r['gl_code'] != null ? ' · GL: ${r['gl_code']}' : ''}',
        trailing: r['is_active'] == true ? 'Active' : 'Inactive',
        trailingColor: r['is_active'] == true ? AppColors.success : AppColors.textTertiary,
      );

  Widget _buildSubmissionRow(Map<String, dynamic> r) => _ListRow(
        icon: CupertinoIcons.clock_fill,
        title: _ruleTypeLabel(r['rule_type']),
        subtitle: '${r['days_limit']} days · grace ${r['grace_days']} days',
        trailing: r['penalty_type']?.toString() ?? 'flag',
      );

  // ── Loading ─────────────────────────────────────────────────────────────────
  Widget _buildLoading() => const Center(
        child: CupertinoActivityIndicator(radius: 16),
      );

  // ── Banners ─────────────────────────────────────────────────────────────────
  Widget _buildBanner(String msg, {required bool isError}) => Container(
        margin: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFE4E4) : const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isError ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC)),
        ),
        child: Row(
          children: [
            Icon(
              isError ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.checkmark_circle_fill,
              size: 18,
              color: isError ? AppColors.danger : const Color(0xFF166534),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(msg,
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: isError ? AppColors.danger : const Color(0xFF166534),
                    fontWeight: FontWeight.w500,
                  )),
            ),
            GestureDetector(
              onTap: () => setState(() {
                if (isError) { _error = null; } else { _successMsg = null; }
              }),
              child: Icon(CupertinoIcons.xmark,
                  size: 15,
                  color: isError ? AppColors.danger : const Color(0xFF166534)),
            ),
          ],
        ),
      );

  // ── Add / Edit Dialogs ────────────────────────────────────────────────────────
  void _showEditCompanyProfileDialog() {
    final cp   = _companyProfile ?? {};
    final currCtrl  = TextEditingController(text: cp['currency']?.toString() ?? 'INR');
    final receiptCtrl = TextEditingController(text: cp['receipt_required_above']?.toString() ?? '500');
    final claimCtrl   = TextEditingController(text: cp['max_claim_period_days']?.toString() ?? '30');
    final autoCtrl    = TextEditingController(text: cp['auto_approve_below']?.toString() ?? '0');
    var   advanceAllowed = cp['advance_request_allowed'] as bool? ?? true;
    var   fyMonth        = (cp['fiscal_year_start_month'] as int?) ?? 4;

    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Material(
          color: Colors.transparent,
          child: Container(
            height: MediaQuery.of(ctx).size.height * 0.72,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Edit Company Profile', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DialogField(label: 'Currency', controller: currCtrl),
                        const SizedBox(height: 16),
                        _DialogField(label: 'Receipt Required Above (₹)', controller: receiptCtrl, numeric: true),
                        const SizedBox(height: 16),
                        _DialogField(label: 'Max Claim Period (days)', controller: claimCtrl, numeric: true),
                        const SizedBox(height: 16),
                        _DialogField(label: 'Auto-Approve Below (₹)', controller: autoCtrl, numeric: true),
                        const SizedBox(height: 16),
                        Text('Fiscal Year Start Month', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: List.generate(12, (i) => i + 1).map((m) => GestureDetector(
                            onTap: () => setLocal(() => fyMonth = m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: fyMonth == m ? AppColors.primary : AppColors.systemBackground,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: fyMonth == m ? AppColors.primary : AppColors.inputBorder),
                              ),
                              child: Text('$m', style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600,
                                color: fyMonth == m ? Colors.white : AppColors.textPrimary,
                              )),
                            ),
                          )).toList(),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Text('Advance Requests Allowed', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            CupertinoSwitch(value: advanceAllowed, onChanged: (v) => setLocal(() => advanceAllowed = v)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _DialogButton(label: 'Cancel', onTap: () => Navigator.pop(ctx))),
                  const SizedBox(width: 12),
                  Expanded(child: _DialogButton(
                    label: 'Save', primary: true,
                    onTap: () {
                      Navigator.pop(ctx);
                      _saveSection('company_profile', {
                        'currency':               currCtrl.text.trim(),
                        'fiscal_year_start_month': fyMonth,
                        'advance_request_allowed': advanceAllowed,
                        'receipt_required_above':  double.tryParse(receiptCtrl.text.trim()) ?? 500,
                        'max_claim_period_days':   int.tryParse(claimCtrl.text.trim()) ?? 30,
                        'auto_approve_below':      double.tryParse(autoCtrl.text.trim()) ?? 0,
                      });
                    },
                  )),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddDesignationDialog() {
    final codeCtrl  = TextEditingController();
    final nameCtrl  = TextEditingController();
    final gradeCtrl = TextEditingController(text: '1');

    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Designation', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _DialogField(label: 'Code (e.g. FE)', controller: codeCtrl),
              const SizedBox(height: 12),
              _DialogField(label: 'Name (e.g. Field Executive)', controller: nameCtrl),
              const SizedBox(height: 12),
              _DialogField(label: 'Grade Level', controller: gradeCtrl, numeric: true),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: _DialogButton(label: 'Cancel', onTap: () => Navigator.pop(ctx))),
                const SizedBox(width: 12),
                Expanded(child: _DialogButton(
                  label: 'Add', primary: true,
                  onTap: () {
                    if (codeCtrl.text.isEmpty || nameCtrl.text.isEmpty) return;
                    Navigator.pop(ctx);
                    final updated = List<dynamic>.from(_designations)
                      ..add({
                        'code':        codeCtrl.text.trim(),
                        'name':        nameCtrl.text.trim(),
                        'grade_level': int.tryParse(gradeCtrl.text.trim()) ?? 1,
                        'is_active':   true,
                      });
                    _saveSection('designations', updated);
                  },
                )),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddExpenseTypeDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final glCtrl   = TextEditingController();
    final maxClaimCtrl = TextEditingController();

    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Expense Type', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              _DialogField(label: 'Code (e.g. LODGING)', controller: codeCtrl),
              const SizedBox(height: 12),
              _DialogField(label: 'Name', controller: nameCtrl),
              const SizedBox(height: 12),
              _DialogField(label: 'GL Code (optional)', controller: glCtrl),
              const SizedBox(height: 12),
              _DialogField(label: 'Max Per Claim (₹, optional)', controller: maxClaimCtrl, numeric: true),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: _DialogButton(label: 'Cancel', onTap: () => Navigator.pop(ctx))),
                const SizedBox(width: 12),
                Expanded(child: _DialogButton(
                  label: 'Add', primary: true,
                  onTap: () {
                    if (codeCtrl.text.isEmpty || nameCtrl.text.isEmpty) return;
                    Navigator.pop(ctx);
                    final updated = List<dynamic>.from(_expenseTypes)
                      ..add({
                        'code':           codeCtrl.text.trim().toUpperCase(),
                        'name':           nameCtrl.text.trim(),
                        'gl_code':        glCtrl.text.trim().isEmpty ? null : glCtrl.text.trim(),
                        'max_per_claim':  double.tryParse(maxClaimCtrl.text.trim()),
                        'receipt_required': true,
                        'taxable':        false,
                        'is_active':      true,
                        'sort_order':     _expenseTypes.length,
                      });
                    _saveSection('expense_types', updated);
                  },
                )),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddWorkflowDialog() {
    final nameCtrl   = TextEditingController();
    final fromCtrl   = TextEditingController(text: '0');
    final toCtrl     = TextEditingController();
    final escCtrl    = TextEditingController(text: '3');
    var   level      = 1;
    var   autoApprove = false;

    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add Approval Workflow', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                _DialogField(label: 'Workflow Name', controller: nameCtrl),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _DialogField(label: 'Amount From (₹)', controller: fromCtrl, numeric: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _DialogField(label: 'Amount To (₹, blank=∞)', controller: toCtrl, numeric: true)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _DialogField(label: 'Level', controller: TextEditingController(text: '$level'), numeric: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _DialogField(label: 'Escalation (days)', controller: escCtrl, numeric: true)),
                ]),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('Auto Approve', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    CupertinoSwitch(value: autoApprove, onChanged: (v) => setLocal(() => autoApprove = v)),
                  ],
                ),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: _DialogButton(label: 'Cancel', onTap: () => Navigator.pop(ctx))),
                  const SizedBox(width: 12),
                  Expanded(child: _DialogButton(
                    label: 'Add', primary: true,
                    onTap: () {
                      if (nameCtrl.text.isEmpty) return;
                      Navigator.pop(ctx);
                      final updated = List<dynamic>.from(_approvalWorkflows)
                        ..add({
                          'workflow_name':   nameCtrl.text.trim(),
                          'amount_from':     double.tryParse(fromCtrl.text.trim()) ?? 0,
                          'amount_to':       toCtrl.text.trim().isEmpty ? null : double.tryParse(toCtrl.text.trim()),
                          'level':           level,
                          'auto_approve':    autoApprove,
                          'escalation_days': int.tryParse(escCtrl.text.trim()) ?? 3,
                          'is_active':       true,
                        });
                      _saveSection('approval_workflows', updated);
                    },
                  )),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────
  String _mealLabel(dynamic t) => const {
    'breakfast': 'Breakfast', 'lunch': 'Lunch',
    'dinner': 'Dinner', 'all_meals': 'All Meals',
  }[t?.toString()] ?? t?.toString() ?? '';

  String _modeLabel(dynamic t) => const {
    'own_vehicle': 'Own Vehicle', 'public': 'Public Transport',
    'cab': 'Cab/Taxi', 'train': 'Train', 'flight': 'Flight',
    'auto': 'Auto/Rickshaw', 'other': 'Other',
  }[t?.toString()] ?? t?.toString() ?? '';

  String _ruleTypeLabel(dynamic t) => const {
    'claim_deadline':      'Claim Deadline',
    'advance_settlement':  'Advance Settlement',
    'monthly_cutoff':      'Monthly Cut-off',
    'amendment_period':    'Amendment Period',
  }[t?.toString()] ?? t?.toString() ?? '';
}

// ─────────────────────────────────────────────────────────────────────────────
// ── Sub-widgets ───────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'active'   => AppColors.success,
      'draft'    => AppColors.warning,
      'archived' => AppColors.textTertiary,
      _          => AppColors.textTertiary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        status == 'none' ? 'No Policy' : status.toUpperCase(),
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: AppTypography.headline.copyWith(
                          color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 0.5, color: AppColors.separator),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary))),
            Text(value, style: AppTypography.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _ListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final Color? trailingColor;
  const _ListRow({required this.icon, required this.title, required this.subtitle, this.trailing, this.trailingColor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.callout.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  Text(subtitle, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: AppTypography.footnote.copyWith(
                  color: trailingColor ?? AppColors.textTertiary, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _VersionRow extends StatelessWidget {
  final Map<String, dynamic> version;
  const _VersionRow({required this.version});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            _StatusChip(status: version['status']?.toString() ?? 'draft'),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('v${version['version_number']} · ${version['policy_name']}',
                      style: AppTypography.callout.copyWith(fontWeight: FontWeight.w600)),
                  if (version['activated_at'] != null)
                    Text('Activated ${_fmt(version['activated_at'])}',
                        style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      );

  String _fmt(dynamic dt) {
    if (dt == null) return '';
    try {
      final d = DateTime.parse(dt.toString()).toLocal();
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) { return dt.toString(); }
  }
}

class _AuditRow extends StatelessWidget {
  final Map<String, dynamic> log;
  const _AuditRow({required this.log});

  @override
  Widget build(BuildContext context) {
    final color = switch (log['action']?.toString()) {
      'ACTIVATE'        => AppColors.success,
      'ARCHIVE'         => AppColors.textTertiary,
      'EXCEPTION_GRANT' => AppColors.warning,
      'DELETE'          => AppColors.danger,
      _                 => AppColors.primary,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.separator),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(log['action']?.toString() ?? '',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${log['table_name']} ${log['field_name'] != null ? '· ${log['field_name']}' : ''}',
                    style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600)),
                if (log['new_value'] != null)
                  Text(log['new_value'].toString(),
                      style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                if (log['reason'] != null)
                  Text('Reason: ${log['reason']}',
                      style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(log['changed_by_name']?.toString() ?? 'System',
                  style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600, fontSize: 11)),
              Text(_fmtDate(log['changed_at']),
                  style: AppTypography.footnote.copyWith(color: AppColors.textTertiary, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtDate(dynamic dt) {
    if (dt == null) return '';
    try {
      final d = DateTime.parse(dt.toString()).toLocal();
      return '${d.day}/${d.month} ${d.hour}:${d.minute.toString().padLeft(2,'0')}';
    } catch (_) { return ''; }
  }
}

class _EmptyRow extends StatelessWidget {
  final String label;
  const _EmptyRow({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Text(label,
            style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
      );
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;
  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.20)),
          ),
          child: Column(
            children: [
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 4),
              Text(label, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool loading;
  final VoidCallback onPressed;
  const _PrimaryButton({required this.label, required this.icon, required this.color, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: loading ? null : onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: loading ? color.withOpacity(0.6) : color,
            borderRadius: BorderRadius.circular(12),
            boxShadow: loading ? [] : [BoxShadow(color: color.withOpacity(0.30), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(label, style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                  ],
                ),
        ),
      );
}

class _SmallEditButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  const _SmallEditButton({required this.onTap, this.icon = CupertinoIcons.pencil});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
      );
}

class _DialogField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool numeric;
  const _DialogField({required this.label, required this.controller, this.numeric = false});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(10),
              color: AppColors.systemBackground,
            ),
            child: TextField(
              controller: controller,
              keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
              style: AppTypography.body.copyWith(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
        ],
      );
}

class _DialogButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool primary;
  const _DialogButton({required this.label, required this.onTap, this.primary = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: primary ? AppColors.primary : AppColors.systemBackground,
            borderRadius: BorderRadius.circular(10),
            border: primary ? null : Border.all(color: AppColors.inputBorder),
          ),
          child: Center(
            child: Text(label, style: TextStyle(
              fontFamily: '.SF Pro Text', fontSize: 15, fontWeight: FontWeight.w600,
              color: primary ? Colors.white : AppColors.textSecondary,
            )),
          ),
        ),
      );
}
