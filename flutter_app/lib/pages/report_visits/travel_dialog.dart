import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'mobile_travel_dialog.dart';
import 'tablet_travel_dialog.dart';
import 'web_travel_dialog.dart';

// ── Design tokens ──────────────────────────────────────────────────────────────
const kTravelDarkBlue  = Color(0xFF1E3A8A);
const kTravelMidBlue   = Color(0xFF1E6FB9);
const kTravelFieldBg   = Color(0xFFF8FAFC);
const kTravelBorder    = Color(0xFFE2E8F0);
const kTravelLabel     = Color(0xFF475569);
const kTravelNote      = Color(0xFF94A3B8);
const kTravelError     = Color(0xFFEF4444);
const _kSuccess        = Color(0xFF16A34A);
const _kSuccessBg      = Color(0xFFF0FDF4);

// ── Transport type ─────────────────────────────────────────────────────────────
enum TransportType { public, private }

/// Returns `null` on success, or an error message string on failure.
typedef TravelSubmitCallback = Future<String?> Function(
  TransportType type,
  String?       km,
  String?       remarks,
);

// ── Entry point ────────────────────────────────────────────────────────────────
Future<void> showTravelDialog({
  required BuildContext         context,
  required TravelSubmitCallback onSubmit,
  required DateTime             date,
  String                        agentName = '',
}) {
  final w = MediaQuery.of(context).size.width;
  if (w > 1024) {
    return showWebTravelDialog(
        context: context, onSubmit: onSubmit, date: date, agentName: agentName);
  } else if (w > 600) {
    return showTabletTravelDialog(
        context: context, onSubmit: onSubmit, date: date, agentName: agentName);
  } else {
    return showMobileTravelDialog(
        context: context, onSubmit: onSubmit, date: date, agentName: agentName);
  }
}

// ── Page states ────────────────────────────────────────────────────────────────
enum _PageState { form, success }

// ── Shared form content ────────────────────────────────────────────────────────
class TravelFormContent extends StatefulWidget {
  final TravelSubmitCallback onSubmit;
  final bool                 showDragHandle;
  final DateTime             date;
  final String               agentName;

  const TravelFormContent({
    super.key,
    required this.onSubmit,
    required this.date,
    this.agentName      = '',
    this.showDragHandle = false,
  });

  @override
  State<TravelFormContent> createState() => _TravelFormContentState();
}

class _TravelFormContentState extends State<TravelFormContent>
    with SingleTickerProviderStateMixin {
  // ── Form state ─────────────────────────────────────────────────────────────
  TransportType _transport    = TransportType.public;
  final _kmCtrl               = TextEditingController();
  final _remarksCtrl          = TextEditingController();
  final _kmFocus              = FocusNode();
  String? _kmError;
  String? _submitError;
  bool    _isSubmitting       = false;

  // ── Page state ─────────────────────────────────────────────────────────────
  _PageState _page            = _PageState.form;

  // ── Success countdown ──────────────────────────────────────────────────────
  Timer?           _timer;
  int              _countdown  = 2;
  late final AnimationController _scaleCtrl;
  late final Animation<double>   _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _scaleAnim = CurvedAnimation(
      parent: _scaleCtrl,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kmCtrl.dispose();
    _remarksCtrl.dispose();
    _kmFocus.dispose();
    _scaleCtrl.dispose();
    super.dispose();
  }

  // ── Validation ─────────────────────────────────────────────────────────────
  bool _validate() {
    if (_transport == TransportType.private) {
      final raw = _kmCtrl.text.trim();
      if (raw.isEmpty) {
        setState(() => _kmError =
            'KM Travelled is required for Private Transport');
        return false;
      }
      final v = double.tryParse(raw);
      if (v == null || v <= 0) {
        setState(() => _kmError = 'Enter a valid distance greater than 0');
        return false;
      }
    }
    setState(() { _kmError = null; _submitError = null; });
    return true;
  }

  // ── Submit flow ────────────────────────────────────────────────────────────
  Future<void> _onSubmitPressed() async {
    if (_isSubmitting) return;
    if (!_validate()) return;

    // Step 1: show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConfirmDialog(date: widget.date),
    );
    if (confirmed != true || !mounted) return;

    // Step 2: call API
    setState(() { _isSubmitting = true; _submitError = null; });

    final km      = _kmCtrl.text.trim().isEmpty ? null : _kmCtrl.text.trim();
    final remarks = _remarksCtrl.text.trim().isEmpty
        ? null
        : _remarksCtrl.text.trim();

    final error = await widget.onSubmit(_transport, km, remarks);

    if (!mounted) return;
    if (error == null) {
      // Step 3: show success screen
      setState(() { _isSubmitting = false; _page = _PageState.success; });
      _scaleCtrl.forward();
      _startCountdown();
    } else {
      setState(() { _isSubmitting = false; _submitError = error; });
    }
  }

  // ── Auto-close countdown ───────────────────────────────────────────────────
  void _startCountdown() {
    _countdown = 2;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _countdown--);
      if (_countdown <= 0) {
        t.cancel();
        if (mounted) Navigator.of(context).pop(true);
      }
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: child,
      ),
      child: _page == _PageState.success
          ? _buildSuccessPage()
          : _buildFormPage(),
    );
  }

  // ── Form page ──────────────────────────────────────────────────────────────
  Widget _buildFormPage() {
    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showDragHandle) _DragHandle(),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 6),
                _buildSubtitle(),
                const SizedBox(height: 22),
                _buildSectionLabel('Transport Mode'),
                const SizedBox(height: 8),
                _buildTransportRow(),
                const SizedBox(height: 18),
                _buildKmField(),
                const SizedBox(height: 5),
                _buildKmNote(),
                const SizedBox(height: 18),
                _buildRemarksField(),
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  _buildSubmitError(),
                ],
                const SizedBox(height: 24),
                const Divider(color: kTravelBorder, height: 1),
                const SizedBox(height: 16),
                _buildFormButtons(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Success page ───────────────────────────────────────────────────────────
  Widget _buildSuccessPage() {
    final dateLabel =
        DateFormat('EEE, d MMM yyyy').format(widget.date);
    final name = widget.agentName.isNotEmpty ? widget.agentName : 'Agent';

    return Container(
      key: const ValueKey('success'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Animated checkmark ───────────────────────────────────────────
          ScaleTransition(
            scale: _scaleAnim,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF16A34A), Color(0xFF22C55E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _kSuccess.withOpacity(0.30),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 44),
            ),
          ),
          const SizedBox(height: 20),

          // ── Title ────────────────────────────────────────────────────────
          const Text(
            'DCR Submitted!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: kTravelDarkBlue,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),

          // ── Agent + date message ─────────────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _kSuccessBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _kSuccess.withOpacity(0.25)),
            ),
            child: Column(
              children: [
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF166534),
                        height: 1.5),
                    children: [
                      TextSpan(
                        text: name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                          text: ' has successfully submitted the DCR'),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 13, color: _kSuccess),
                    const SizedBox(width: 5),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kSuccess,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Countdown bar ────────────────────────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.0, end: 0.0),
              duration: const Duration(seconds: 2),
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 4,
                backgroundColor: kTravelBorder,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(_kSuccess),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Closing in $_countdown second${_countdown == 1 ? '' : 's'}…',
            style: const TextStyle(
                fontSize: 12, color: kTravelNote),
          ),
          const SizedBox(height: 20),

          // ── Close button ─────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Close'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kTravelDarkBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                textStyle: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Form sub-widgets ───────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kTravelDarkBlue, kTravelMidBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: kTravelMidBlue.withOpacity(0.30),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.route_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Travel Information',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: kTravelDarkBlue,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Padding(
      padding: EdgeInsets.only(left: 58),
      child: Text(
        'Required to finalise your Daily Call Report',
        style: TextStyle(fontSize: 12.5, color: kTravelNote),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: kTravelLabel,
        letterSpacing: 0.4,
      ),
    );
  }

  Widget _buildTransportRow() {
    return Row(
      children: [
        Expanded(
          child: _TransportCard(
            label: 'Public',
            sublabel: 'Bus / Train / Auto',
            icon: Icons.directions_bus_rounded,
            selected: _transport == TransportType.public,
            onTap: () => setState(() {
              _transport = TransportType.public;
              _kmError   = null;
            }),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TransportCard(
            label: 'Private',
            sublabel: 'Car / Bike / Cab',
            icon: Icons.directions_car_filled_rounded,
            selected: _transport == TransportType.private,
            onTap: () => setState(
                () => _transport = TransportType.private),
          ),
        ),
      ],
    );
  }

  Widget _buildKmField() {
    final isPrivate = _transport == TransportType.private;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionLabel('KM Travelled'),
            if (isPrivate)
              const Text(' *',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kTravelError)),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: kTravelFieldBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _kmError != null
                  ? kTravelError
                  : isPrivate
                      ? kTravelMidBlue.withOpacity(0.45)
                      : kTravelBorder,
              width: isPrivate ? 1.5 : 1.0,
            ),
            boxShadow: isPrivate
                ? [
                    BoxShadow(
                      color: kTravelMidBlue.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: TextField(
            controller: _kmCtrl,
            focusNode: _kmFocus,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B)),
            decoration: InputDecoration(
              hintText: 'Enter kilometres',
              hintStyle:
                  const TextStyle(color: kTravelNote, fontSize: 14),
              prefixIcon: Icon(Icons.speed_rounded,
                  size: 18,
                  color: isPrivate ? kTravelMidBlue : kTravelNote),
              suffixText: 'km',
              suffixStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: kTravelNote),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 13),
            ),
            onChanged: (_) {
              if (_kmError != null) setState(() => _kmError = null);
            },
          ),
        ),
        if (_kmError != null)
          Padding(
            padding: const EdgeInsets.only(top: 5, left: 2),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 13, color: kTravelError),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _kmError!,
                    style: const TextStyle(
                        fontSize: 11.5,
                        color: kTravelError,
                        height: 1.3),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildKmNote() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline_rounded,
              size: 12, color: kTravelNote),
        ),
        SizedBox(width: 5),
        Expanded(
          child: Text(
            'Note: Kilometer Travelled is mandatory only for Private Transport',
            style: TextStyle(
                fontSize: 11.5, color: kTravelNote, height: 1.45),
          ),
        ),
      ],
    );
  }

  Widget _buildRemarksField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel('Remarks'),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: kTravelFieldBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kTravelBorder),
          ),
          child: TextField(
            controller: _remarksCtrl,
            maxLines: 3,
            style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1E293B),
                height: 1.5),
            decoration: const InputDecoration(
              hintText: 'Optional — add any travel notes…',
              hintStyle:
                  TextStyle(color: kTravelNote, fontSize: 13.5),
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitError() {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: kTravelError.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: kTravelError.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 16, color: kTravelError),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _submitError!,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: kTravelError,
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: kTravelLabel,
            padding: const EdgeInsets.symmetric(
                horizontal: 18, vertical: 11),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Cancel',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500)),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _onSubmitPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: kTravelMidBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor:
                kTravelMidBlue.withOpacity(0.45),
            disabledForegroundColor: Colors.white70,
            padding: const EdgeInsets.symmetric(
                horizontal: 22, vertical: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
            elevation: 0,
            shadowColor: Colors.transparent,
            textStyle: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline_rounded,
                        size: 16),
                    SizedBox(width: 6),
                    Text('Submit DCR'),
                  ],
                ),
        ),
      ],
    );
  }
}

// ── Confirmation dialog ────────────────────────────────────────────────────────
class _ConfirmDialog extends StatelessWidget {
  final DateTime date;
  const _ConfirmDialog({required this.date});

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        DateFormat('EEEE, d MMMM yyyy').format(date);

    return AlertDialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      titlePadding:
          const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding:
          const EdgeInsets.fromLTRB(20, 14, 20, 0),
      actionsPadding:
          const EdgeInsets.fromLTRB(12, 12, 16, 16),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: kTravelMidBlue.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.help_outline_rounded,
                color: kTravelMidBlue, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Confirm Submission',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kTravelDarkBlue,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Are you sure you want to submit the final DCR for:',
            style: TextStyle(
                fontSize: 14,
                color: kTravelLabel,
                height: 1.5),
          ),
          const SizedBox(height: 10),
          // Highlighted date box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: kTravelMidBlue.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: kTravelMidBlue.withOpacity(0.20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 16, color: kTravelMidBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dateLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: kTravelDarkBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded,
                  size: 14,
                  color: Color(0xFFB45309)),
              SizedBox(width: 5),
              Expanded(
                child: Text(
                  'This action cannot be undone.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFB45309),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: kTravelLabel,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          child: const Text('Cancel',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: kTravelMidBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            elevation: 0,
            textStyle: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: const Text('Yes, Submit'),
        ),
      ],
    );
  }
}

// ── Transport card ─────────────────────────────────────────────────────────────
class _TransportCard extends StatelessWidget {
  final String       label;
  final String       sublabel;
  final IconData     icon;
  final bool         selected;
  final VoidCallback onTap;

  const _TransportCard({
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? kTravelMidBlue.withOpacity(0.07)
              : kTravelFieldBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? kTravelMidBlue : kTravelBorder,
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: kTravelMidBlue.withOpacity(0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: selected
                      ? kTravelMidBlue
                      : const Color(0xFFCBD5E1),
                  width: selected ? 5.5 : 2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? kTravelMidBlue : kTravelLabel,
                    ),
                  ),
                  Text(
                    sublabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: selected
                          ? kTravelMidBlue.withOpacity(0.7)
                          : kTravelNote,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: selected ? 1.0 : 0.0,
              child: Icon(icon, size: 16, color: kTravelMidBlue),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Drag handle (mobile only) ──────────────────────────────────────────────────
class _DragHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Center(
        child: Container(
          width: 38,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFCBD5E1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}
