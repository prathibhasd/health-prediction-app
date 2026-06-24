import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

class EntityFeatureSettingsPage extends StatefulWidget {
  const EntityFeatureSettingsPage({super.key});

  @override
  State<EntityFeatureSettingsPage> createState() =>
      _EntityFeatureSettingsPageState();
}

class _EntityFeatureSettingsPageState
    extends State<EntityFeatureSettingsPage> {
  // ── Controllers ───────────────────────────────────────────────────────────
  final _collCtrl = TextEditingController();
  final _srcCtrl  = TextEditingController();

  // ── State ─────────────────────────────────────────────────────────────────
  bool    _locationEnabled = true;
  bool    _loading         = true;
  bool    _saving          = false;
  String? _error;
  String? _successMsg;
  int     _roleId          = 2;

  // ── Original values (for Reset) ───────────────────────────────────────────
  double  _origColl    = 2.00;
  double  _origSrc     = 10.00;
  bool    _origLocEnab = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _collCtrl.dispose();
    _srcCtrl.dispose();
    super.dispose();
  }

  // ── Initialise: read roleId then fetch settings ───────────────────────────

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _roleId = prefs.getInt('pg_role_id') ?? 2;
    await _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.get(UrlApi.entityFeatureSettings(_roleId));
    if (!mounted) return;
    if (res['success'] == true) {
      final d = res['data'] as Map<String, dynamic>? ?? {};
      final coll = double.tryParse(d['kms_collection_limit']?.toString() ?? '') ?? 2.00;
      final src  = double.tryParse(d['kms_sourcing_limit']?.toString()   ?? '') ?? 10.00;
      final loc  = d['location_enabled'] == true;
      _origColl    = coll;
      _origSrc     = src;
      _origLocEnab = loc;
      setState(() {
        _collCtrl.text      = coll.toStringAsFixed(2);
        _srcCtrl.text       = src.toStringAsFixed(2);
        _locationEnabled    = loc;
        _loading            = false;
      });
    } else {
      setState(() {
        _error   = res['error']?.toString() ?? 'Failed to load settings';
        _loading = false;
      });
    }
  }

  // ── Validate ──────────────────────────────────────────────────────────────

  String? _validate() {
    if (_collCtrl.text.trim().isEmpty) return 'Collection KM limit is required';
    if (double.tryParse(_collCtrl.text.trim()) == null) {
      return 'Collection KM limit must be a valid number';
    }
    if (_srcCtrl.text.trim().isEmpty) return 'Sourcing KM limit is required';
    if (double.tryParse(_srcCtrl.text.trim()) == null) {
      return 'Sourcing KM limit must be a valid number';
    }
    return null;
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    setState(() { _successMsg = null; _error = null; });
    final validErr = _validate();
    if (validErr != null) {
      setState(() => _error = validErr);
      return;
    }
    setState(() => _saving = true);
    final res = await ApiService.post(UrlApi.entityFeatureSettingsSave, {
      'role_id':              _roleId,
      'kms_collection_limit': double.parse(_collCtrl.text.trim()),
      'kms_sourcing_limit':   double.parse(_srcCtrl.text.trim()),
      'location_enabled':     _locationEnabled,
    }, auth: true);
    if (!mounted) return;
    if (res['success'] == true) {
      final d = res['data'] as Map<String, dynamic>? ?? {};
      _origColl    = double.tryParse(d['kms_collection_limit']?.toString() ?? '') ??
          double.parse(_collCtrl.text.trim());
      _origSrc     = double.tryParse(d['kms_sourcing_limit']?.toString() ?? '') ??
          double.parse(_srcCtrl.text.trim());
      _origLocEnab = _locationEnabled;
      setState(() {
        _saving     = false;
        _successMsg = 'Entity Feature Settings updated successfully.';
      });
    } else {
      setState(() {
        _saving = false;
        _error  = res['error']?.toString() ?? 'Failed to save settings';
      });
    }
  }

  // ── Reset ─────────────────────────────────────────────────────────────────

  void _reset() {
    setState(() {
      _collCtrl.text   = _origColl.toStringAsFixed(2);
      _srcCtrl.text    = _origSrc.toStringAsFixed(2);
      _locationEnabled = _origLocEnab;
      _error           = null;
      _successMsg      = null;
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: _loading
            ? const Center(child: CupertinoActivityIndicator(radius: 16))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    if (_successMsg != null) ...[
                      _buildSuccessBanner(),
                      const SizedBox(height: 16),
                    ],
                    if (_error != null) ...[
                      _buildErrorBanner(),
                      const SizedBox(height: 16),
                    ],
                    _buildFormCard(),
                  ],
                ),
              ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Entity Feature Settings',
            style: AppTypography.title1.copyWith(
              color:      AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Entity Features & Km Limit',
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textSecondary),
          ),
        ],
      );

  // ── Success banner ────────────────────────────────────────────────────────

  Widget _buildSuccessBanner() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:        const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(10),
          border:       Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.checkmark_circle_fill,
                size: 18, color: Color(0xFF166534)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _successMsg!,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   14,
                  color:      Color(0xFF166534),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _successMsg = null),
              child: const Icon(CupertinoIcons.xmark,
                  size: 15, color: Color(0xFF166534)),
            ),
          ],
        ),
      );

  // ── Error banner ──────────────────────────────────────────────────────────

  Widget _buildErrorBanner() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:        const Color(0xFFFFE4E4),
          borderRadius: BorderRadius.circular(10),
          border:       Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle_fill,
                size: 18, color: AppColors.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _error!,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   14,
                  color:      AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _error = null),
              child: const Icon(CupertinoIcons.xmark,
                  size: 15, color: AppColors.danger),
            ),
          ],
        ),
      );

  // ── Form card ─────────────────────────────────────────────────────────────

  Widget _buildFormCard() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:      Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset:     const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card title
              Text(
                'Entity Feature Settings',
                style: AppTypography.headline.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure KM limits and location tracking for your role.',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              const Divider(height: 1, thickness: 0.5, color: AppColors.separator),
              const SizedBox(height: 24),

              // Field 1: KMs Bound Limit (Collection)
              _buildFieldLabel('Kms Bound Limit (Collection)'),
              const SizedBox(height: 8),
              _buildNumberField(
                controller:  _collCtrl,
                hint:        '2.00',
                prefix:      CupertinoIcons.location_circle,
              ),
              const SizedBox(height: 20),

              // Field 2: KMs Bound Limit (Sourcing)
              _buildFieldLabel('Kms Bound Limit (Sourcing)'),
              const SizedBox(height: 8),
              _buildNumberField(
                controller:  _srcCtrl,
                hint:        '10.00',
                prefix:      CupertinoIcons.location_circle_fill,
              ),
              const SizedBox(height: 20),

              // Field 3: Location Enabled
              _buildFieldLabel('Location Enabled?'),
              const SizedBox(height: 8),
              _buildLocationDropdown(),
              const SizedBox(height: 32),

              // Buttons
              _buildButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) => Text(
        label,
        style: AppTypography.footnote.copyWith(
          color:      AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _buildNumberField({
    required TextEditingController controller,
    required String hint,
    required IconData prefix,
  }) =>
      Container(
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(prefix, size: 16, color: AppColors.primary),
            ),
            Expanded(
              child: TextField(
                controller:  controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.body.copyWith(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText:       hint,
                  hintStyle:      AppTypography.body
                      .copyWith(color: AppColors.textTertiary),
                  border:         InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 0),
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'km',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary),
              ),
            ),
          ],
        ),
      );

  Widget _buildLocationDropdown() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<bool>(
            value:      _locationEnabled,
            isExpanded: true,
            icon: const Icon(Icons.arrow_drop_down,
                color: AppColors.textSecondary),
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            items: const [
              DropdownMenuItem(
                value: true,
                child: Row(
                  children: [
                    Icon(CupertinoIcons.location_fill,
                        size: 15, color: Color(0xFF166534)),
                    SizedBox(width: 8),
                    Text('Yes'),
                  ],
                ),
              ),
              DropdownMenuItem(
                value: false,
                child: Row(
                  children: [
                    Icon(CupertinoIcons.location_slash_fill,
                        size: 15, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('No'),
                  ],
                ),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _locationEnabled = v);
            },
          ),
        ),
      );

  Widget _buildButtons() => Row(
        children: [
          // Submit button
          Expanded(
            child: GestureDetector(
              onTap: _saving ? null : _submit,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 48,
                decoration: BoxDecoration(
                  color:        _saving
                      ? AppColors.primary.withOpacity(0.6)
                      : AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _saving
                      ? []
                      : [
                          BoxShadow(
                            color:      AppColors.primary.withOpacity(0.30),
                            blurRadius: 8,
                            offset:     const Offset(0, 3),
                          ),
                        ],
                ),
                child: Center(
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Submit',
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize:   15,
                            fontWeight: FontWeight.w600,
                            color:      Colors.white,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Reset button
          Expanded(
            child: GestureDetector(
              onTap: _saving ? null : _reset,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color:        AppColors.systemBackground,
                  borderRadius: BorderRadius.circular(10),
                  border:       Border.all(color: AppColors.inputBorder),
                ),
                child: Center(
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   15,
                      fontWeight: FontWeight.w600,
                      color:      AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}
