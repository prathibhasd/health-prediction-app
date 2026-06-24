import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/visit_model.dart';
import '../../views/manage_visits/dcr_edit_view.dart';

/// State controller for the DCR Edit screen.
/// Pre-populates text controllers from [visit] and handles save / submit.
class DcrEditPage extends StatefulWidget {
  final VisitModel visit;

  const DcrEditPage({super.key, required this.visit});

  @override
  State<DcrEditPage> createState() => _DcrEditPageState();
}

class _DcrEditPageState extends State<DcrEditPage> {
  late final TextEditingController _purposeCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _collectedUnitsCtrl;
  late final TextEditingController _targetUnitsCtrl;
  late final TextEditingController _donorsContactedCtrl;
  late final TextEditingController _donorsDonatedCtrl;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final v = widget.visit;
    _purposeCtrl        = TextEditingController(text: v.purpose);
    _notesCtrl          = TextEditingController(text: v.notes ?? '');
    _collectedUnitsCtrl = TextEditingController(
        text: v.collectedUnits?.toString() ?? '');
    _targetUnitsCtrl    = TextEditingController(
        text: v.targetUnits?.toString() ?? '');
    _donorsContactedCtrl = TextEditingController(
        text: v.donorsContacted?.toString() ?? '');
    _donorsDonatedCtrl  = TextEditingController(
        text: v.donorsDonated?.toString() ?? '');
  }

  @override
  void dispose() {
    _purposeCtrl.dispose();
    _notesCtrl.dispose();
    _collectedUnitsCtrl.dispose();
    _targetUnitsCtrl.dispose();
    _donorsContactedCtrl.dispose();
    _donorsDonatedCtrl.dispose();
    super.dispose();
  }

  VisitModel _buildUpdatedVisit({DCRStatus? overrideStatus}) {
    return widget.visit.copyWith(
      purpose: _purposeCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim(),
      collectedUnits:
          int.tryParse(_collectedUnitsCtrl.text.trim()),
      targetUnits:
          int.tryParse(_targetUnitsCtrl.text.trim()),
      donorsContacted:
          int.tryParse(_donorsContactedCtrl.text.trim()),
      donorsDonated:
          int.tryParse(_donorsDonatedCtrl.text.trim()),
      dcrStatus: overrideStatus ?? widget.visit.dcrStatus,
    );
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    // Simulate API call
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    setState(() => _isSaving = false);
    if (context.mounted) context.pop(_buildUpdatedVisit());
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    // Simulate API call
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    setState(() => _isSaving = false);
    if (context.mounted) {
      context.pop(_buildUpdatedVisit(overrideStatus: DCRStatus.submitted));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DcrEditView(
      visit: widget.visit,
      purposeCtrl: _purposeCtrl,
      notesCtrl: _notesCtrl,
      collectedUnitsCtrl: _collectedUnitsCtrl,
      targetUnitsCtrl: _targetUnitsCtrl,
      donorsContactedCtrl: _donorsContactedCtrl,
      donorsDonatedCtrl: _donorsDonatedCtrl,
      isSaving: _isSaving,
      onSave: _handleSave,
      onSubmit: _handleSubmit,
    );
  }
}
