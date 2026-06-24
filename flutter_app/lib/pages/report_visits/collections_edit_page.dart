import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/collection_form_view.dart';

/// Edit page for an existing collection report (draft or rejected only).
/// Receives a [CollectionReportModel] via GoRouter extra.
class CollectionsEditPage extends StatefulWidget {
  final CollectionReportModel report;

  const CollectionsEditPage({super.key, required this.report});

  @override
  State<CollectionsEditPage> createState() => _CollectionsEditPageState();
}

class _CollectionsEditPageState extends State<CollectionsEditPage> {
  late int _wholeBlood;
  late int _platelets;
  late int _plasma;
  late int _packedRbc;
  late int _newDonors;
  late int _repeatDonors;
  late int _donorFollowups;

  late final TextEditingController _remarksCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.report;
    _wholeBlood      = r.wholeBloodUnits;
    _platelets        = r.plateletsUnits;
    _plasma           = r.plasmaUnits;
    _packedRbc        = r.packedRbcUnits;
    _newDonors        = r.newDonorsRegistered;
    _repeatDonors     = r.repeatDonors;
    _donorFollowups   = r.donorFollowups;
    _remarksCtrl      = TextEditingController(text: r.remarks ?? '');
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    final res = await ApiService.put(
      UrlApi.reportVisitsCollection(widget.report.id),
      {
        'wholeBloodUnits':     _wholeBlood,
        'plateletsUnits':      _platelets,
        'plasmaUnits':         _plasma,
        'packedRbcUnits':      _packedRbc,
        'newDonorsRegistered': _newDonors,
        'repeatDonors':        _repeatDonors,
        'donorFollowups':      _donorFollowups,
        'remarks':             _remarksCtrl.text.trim(),
      },
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      debugPrint('[Phase5] Collection report #${widget.report.id} updated');
      context.pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to update report');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.xmark, color: AppColors.primary, size: 20),
        ),
        middle: Text(
          'Edit Report',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
        trailing: GestureDetector(
          onTap: _isSaving ? null : _save,
          child: _isSaving
              ? const CupertinoActivityIndicator()
              : Text(
                  'Save',
                  style: AppTypography.headline.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 24,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: CollectionFormView(
          bloodBankName:          widget.report.bloodBankName,
          visitType:              widget.report.visitType,
          wholeBloodUnits:        _wholeBlood,
          plateletsUnits:         _platelets,
          plasmaUnits:            _plasma,
          packedRbcUnits:         _packedRbc,
          newDonorsRegistered:    _newDonors,
          repeatDonors:           _repeatDonors,
          donorFollowups:         _donorFollowups,
          remarksController:      _remarksCtrl,
          documents:              widget.report.documents,
          onWholeBloodChanged:    (v) => setState(() => _wholeBlood = v),
          onPlateletsChanged:     (v) => setState(() => _platelets = v),
          onPlasmaChanged:        (v) => setState(() => _plasma = v),
          onPackedRbcChanged:     (v) => setState(() => _packedRbc = v),
          onNewDonorsChanged:     (v) => setState(() => _newDonors = v),
          onRepeatDonorsChanged:  (v) => setState(() => _repeatDonors = v),
          onDonorFollowupsChanged:(v) => setState(() => _donorFollowups = v),
        ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
