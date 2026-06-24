// ignore_for_file: use_build_context_synchronously
import 'dart:math' show min, max;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Inline model
// ─────────────────────────────────────────────────────────────────────────────

class _LlExec {
  final int    id;
  final String name;
  final String designation;

  const _LlExec({
    required this.id,
    required this.name,
    required this.designation,
  });

  factory _LlExec.fromJson(Map<String, dynamic> j) => _LlExec(
        id:          j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name:        (j['name'] ?? j['full_name'] ?? '').toString(),
        designation: (j['role_name'] ?? j['designation'] ?? j['role'] ?? '').toString(),
      );
}

class _LlLocation {
  final int    id;
  final double latitude;
  final double longitude;
  final String address;
  final String capturedAt;

  const _LlLocation({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.capturedAt,
  });

  factory _LlLocation.fromJson(Map<String, dynamic> j) => _LlLocation(
        id:         j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        latitude:   (j['latitude']  as num).toDouble(),
        longitude:  (j['longitude'] as num).toDouble(),
        address:    (j['address']   ?? '').toString(),
        capturedAt: (j['captured_at'] ?? '').toString(),
      );

  LatLng get latLng => LatLng(latitude, longitude);
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class UserLiveLocationPage extends StatefulWidget {
  const UserLiveLocationPage({super.key});

  @override
  State<UserLiveLocationPage> createState() => _UserLiveLocationPageState();
}

class _UserLiveLocationPageState extends State<UserLiveLocationPage> {
  // ── Date ─────────────────────────────────────────────────────────────────
  DateTime _selectedDate = DateTime.now();

  // ── Executives ────────────────────────────────────────────────────────────
  List<_LlExec> _allExecs      = [];
  List<_LlExec> _filteredExecs = [];
  bool          _loadingExecs  = false;
  int?          _selectedExecId;

  final TextEditingController _searchCtrl = TextEditingController();

  // ── Map ───────────────────────────────────────────────────────────────────
  GoogleMapController? _mapCtrl;
  Set<Marker>   _markers   = {};
  Set<Polyline> _polylines = {};
  MapType       _mapType   = MapType.normal;

  // ── Location state ────────────────────────────────────────────────────────
  bool  _loadingLocations = false;
  bool  _noData           = false;

  static const CameraPosition _kIndia = CameraPosition(
    target: LatLng(20.5937, 78.9629),
    zoom: 5,
  );

  @override
  void initState() {
    super.initState();
    _loadExecs();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  // ── Search filter ─────────────────────────────────────────────────────────

  void _onSearch() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filteredExecs = q.isEmpty
          ? List.of(_allExecs)
          : _allExecs
              .where((e) =>
                  e.name.toLowerCase().contains(q) ||
                  e.designation.toLowerCase().contains(q))
              .toList();
    });
  }

  // ── Load executives ───────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    setState(() => _loadingExecs = true);
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      final list = (raw is List ? raw : <dynamic>[])
          .map((e) => _LlExec.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _allExecs      = list;
        _filteredExecs = List.of(list);
        _loadingExecs  = false;
      });
    } else {
      setState(() => _loadingExecs = false);
    }
  }

  // ── Submit (date changed) ─────────────────────────────────────────────────

  void _onSubmit() {
    setState(() {
      _selectedExecId   = null;
      _markers          = {};
      _polylines        = {};
      _noData           = false;
      _loadingLocations = false;
    });
    _mapCtrl?.animateCamera(CameraUpdate.newCameraPosition(_kIndia));
  }

  // ── Load locations for selected executive ─────────────────────────────────

  Future<void> _loadLocations(int execId) async {
    setState(() {
      _selectedExecId   = execId;
      _loadingLocations = true;
      _noData           = false;
      _markers          = {};
      _polylines        = {};
    });

    final dateStr = _fmtApi(_selectedDate);
    final res = await ApiService.get(
      UrlApi.userLocations,
      queryParams: {'user_id': '$execId', 'date': dateStr},
    );

    if (!mounted) return;

    if (res['success'] != true) {
      setState(() => _loadingLocations = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(
            res['error']?.toString() ?? 'Failed to fetch locations')),
      );
      return;
    }

    final rawData = res['data'];
    final rawList = rawData is List ? rawData : <dynamic>[];
    if (rawList.isEmpty) {
      setState(() {
        _loadingLocations = false;
        _noData           = true;
      });
      _mapCtrl?.animateCamera(CameraUpdate.newCameraPosition(_kIndia));
      return;
    }

    final locations = rawList
        .map((e) => _LlLocation.fromJson(e as Map<String, dynamic>))
        .toList();

    // Build numbered markers
    final markers   = <Marker>{};
    final polyPts   = <LatLng>[];

    for (int i = 0; i < locations.length; i++) {
      final loc   = locations[i];
      final icon  = await _createNumberedMarker(i + 1);
      final timeStr = _formatTime(loc.capturedAt);
      markers.add(Marker(
        markerId: MarkerId('loc_${loc.id}'),
        position: loc.latLng,
        icon:     icon,
        infoWindow: InfoWindow(
          title:   loc.address.isNotEmpty ? loc.address : 'Location ${i + 1}',
          snippet: timeStr,
        ),
      ));
      polyPts.add(loc.latLng);
    }

    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      points:    polyPts,
      color:     AppColors.primary,
      width:     3,
      patterns:  [PatternItem.dash(12), PatternItem.gap(6)],
    );

    if (!mounted) return;
    setState(() {
      _markers          = markers;
      _polylines        = {polyline};
      _loadingLocations = false;
      _noData           = false;
    });

    _fitBounds(locations);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmtApi(DateTime d) =>
      '${d.year}-${_p2(d.month)}-${_p2(d.day)}';

  String _fmtDisplay(DateTime d) =>
      '${_p2(d.day)}-${_p2(d.month)}-${d.year}';

  String _p2(int v) => v.toString().padLeft(2, '0');

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h  = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m  = dt.minute.toString().padLeft(2, '0');
      final ap = dt.hour < 12 ? 'AM' : 'PM';
      return '$h:$m $ap';
    } catch (_) {
      return iso;
    }
  }

  void _fitBounds(List<_LlLocation> locs) {
    if (_mapCtrl == null || locs.isEmpty) return;
    if (locs.length == 1) {
      _mapCtrl!.animateCamera(
        CameraUpdate.newLatLngZoom(locs[0].latLng, 14),
      );
      return;
    }
    double minLat = double.infinity, maxLat = -double.infinity;
    double minLng = double.infinity, maxLng = -double.infinity;
    for (final l in locs) {
      minLat = min(minLat, l.latitude);
      maxLat = max(maxLat, l.latitude);
      minLng = min(minLng, l.longitude);
      maxLng = max(maxLng, l.longitude);
    }
    _mapCtrl!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        60,
      ),
    );
  }

  /// Paints a numbered circle bitmap for use as a map marker icon.
  Future<BitmapDescriptor> _createNumberedMarker(int n) async {
    const double size = 44;
    final recorder = ui.PictureRecorder();
    final canvas   = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));

    // Filled circle
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2,
      Paint()..color = AppColors.primary,
    );
    // White border ring
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 2,
      Paint()
        ..color       = Colors.white
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Number text
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign:  TextAlign.center,
      fontSize:   n >= 10 ? 15 : 18,
    ))
      ..pushStyle(ui.TextStyle(
        color:      const ui.Color(0xFFFFFFFF),
        fontSize:   n >= 10 ? 15 : 18,
        fontWeight: ui.FontWeight.bold,
      ))
      ..addText('$n');

    final para = pb.build()
      ..layout(const ui.ParagraphConstraints(width: size));
    canvas.drawParagraph(
      para,
      Offset(0, (size - para.height) / 2),
    );

    final picture = recorder.endRecording();
    final image   = await picture.toImage(size.toInt(), size.toInt());
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(
        byteData!.buffer.asUint8List() as Uint8List);
  }

  // ── Date picker ───────────────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context:      context,
      initialDate:  _selectedDate,
      firstDate:    DateTime(2020),
      lastDate:     DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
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
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPageHeader(),
              const SizedBox(height: 16),
              _buildFilterBar(),
              const SizedBox(height: 16),
              Expanded(child: _buildMainContent()),
            ],
          ),
        ),
      ),
    );
  }

  // ── Page header ───────────────────────────────────────────────────────────

  Widget _buildPageHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'User Live Location',
          style: AppTypography.title1.copyWith(
            color:      AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'User Live Location / View',
          style: AppTypography.subheadline
              .copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // ── Filter bar ────────────────────────────────────────────────────────────

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Date picker tile
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border:       Border.all(color: AppColors.inputBorder),
                borderRadius: BorderRadius.circular(8),
                color:        AppColors.systemBackground,
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.calendar,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    _fmtDisplay(_selectedDate),
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_drop_down,
                      size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Submit button
          GestureDetector(
            onTap: _onSubmit,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color:        const Color(0xFF1B5E20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.checkmark_circle_fill,
                      size: 15, color: Colors.white),
                  const SizedBox(width: 6),
                  Text('Submit',
                      style: AppTypography.footnote.copyWith(
                          color:      Colors.white,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Main two-panel content ────────────────────────────────────────────────

  Widget _buildMainContent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left panel — executives list
        SizedBox(
          width: 260,
          child: _buildExecPanel(),
        ),
        const SizedBox(width: 12),
        // Right panel — map
        Expanded(child: _buildMapPanel()),
      ],
    );
  }

  // ── Left panel ────────────────────────────────────────────────────────────

  Widget _buildExecPanel() {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Panel header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Text(
              'Executives',
              style: AppTypography.headline.copyWith(
                color:      AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          // Search box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: TextField(
              controller: _searchCtrl,
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText:  'Search Executive...',
                hintStyle: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary),
                prefixIcon: const Icon(CupertinoIcons.search,
                    size: 15, color: AppColors.textTertiary),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 10),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder)),
                filled:    true,
                fillColor: AppColors.systemBackground,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 0.5, color: AppColors.separator),
          // List
          Expanded(child: _buildExecList()),
        ],
      ),
    );
  }

  Widget _buildExecList() {
    if (_loadingExecs) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_filteredExecs.isEmpty) {
      return Center(
        child: Text(
          _allExecs.isEmpty ? 'No executives found' : 'No match',
          style: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: _filteredExecs.length,
      separatorBuilder: (_, __) => const Divider(
          height: 1, thickness: 0.5, color: AppColors.separator),
      itemBuilder: (_, i) {
        final exec    = _filteredExecs[i];
        final isSelected = exec.id == _selectedExecId;
        return GestureDetector(
          onTap: () => _loadLocations(exec.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            color: isSelected
                ? AppColors.primary.withOpacity(0.07)
                : Colors.transparent,
            child: Row(
              children: [
                // Teal left border for selected item
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 3,
                  height: 58,
                  color: isSelected
                      ? AppColors.primary
                      : Colors.transparent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exec.name,
                          style: AppTypography.footnote.copyWith(
                            color:      AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          exec.designation,
                          style: AppTypography.caption
                              .copyWith(color: AppColors.textTertiary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                if (isSelected && _loadingLocations)
                  const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Right map panel ───────────────────────────────────────────────────────

  Widget _buildMapPanel() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset:     const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Google Map
          GoogleMap(
            initialCameraPosition: _kIndia,
            mapType:     _mapType,
            markers:     _markers,
            polylines:   _polylines,
            zoomControlsEnabled:       true,
            compassEnabled:            true,
            myLocationButtonEnabled:   false,
            mapToolbarEnabled:         false,
            onMapCreated: (ctrl) {
              setState(() => _mapCtrl = ctrl);
            },
          ),

          // Map type toggle (top-right)
          Positioned(
            top: 12, right: 12,
            child: _buildMapTypeToggle(),
          ),

          // Loading overlay
          if (_loadingLocations)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(
                    color: Colors.white),
              ),
            ),

          // No-data overlay
          if (_noData && !_loadingLocations)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color:        Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color:      Colors.black.withOpacity(0.12),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Text(
                      'No location data found for selected date',
                      style: AppTypography.footnote.copyWith(
                          color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapTypeToggle() {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.15),
            blurRadius: 6,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MapTypeBtn(
            label:    'Map',
            selected: _mapType == MapType.normal,
            onTap:    () => setState(() => _mapType = MapType.normal),
            isLeft:   true,
          ),
          Container(width: 1, height: 32, color: AppColors.separator),
          _MapTypeBtn(
            label:    'Satellite',
            selected: _mapType == MapType.satellite,
            onTap:    () => setState(() => _mapType = MapType.satellite),
            isLeft:   false,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Map type toggle button
// ─────────────────────────────────────────────────────────────────────────────

class _MapTypeBtn extends StatelessWidget {
  final String       label;
  final bool         selected;
  final VoidCallback onTap;
  final bool         isLeft;

  const _MapTypeBtn({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.horizontal(
            left:  isLeft  ? const Radius.circular(8) : Radius.zero,
            right: !isLeft ? const Radius.circular(8) : Radius.zero,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color:      selected ? Colors.white : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
