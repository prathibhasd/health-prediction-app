import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/collection_form_view.dart';

/// Page for adding a new collection report for a visit on a given date.
/// Receives a [VisitModel] (passed via GoRouter extra) to pre-fill blood bank.
class UpdateCollectionsPage extends StatefulWidget {
  final VisitModel visit;

  const UpdateCollectionsPage({super.key, required this.visit});

  @override
  State<UpdateCollectionsPage> createState() => _UpdateCollectionsPageState();
}

class _UpdateCollectionsPageState extends State<UpdateCollectionsPage> {
  int _wholeBlood = 0;
  int _platelets = 0;
  int _plasma = 0;
  int _packedRbc = 0;
  int _newDonors = 0;
  int _repeatDonors = 0;
  int _donorFollowups = 0;

  final _remarksCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    final res = await ApiService.post(
      UrlApi.reportVisitsAddCollection,
      {
        'visitId':             int.tryParse(widget.visit.id) ?? 0,
        'bloodBankId':         int.tryParse(widget.visit.bloodBankId) ?? 0,
        'reportDate':          DateFormat('yyyy-MM-dd').format(widget.visit.visitDate),
        'visitType':           widget.visit.visitType.name,
        'wholeBloodUnits':     _wholeBlood,
        'plateletsUnits':      _platelets,
        'plasmaUnits':         _plasma,
        'packedRbcUnits':      _packedRbc,
        'newDonorsRegistered': _newDonors,
        'repeatDonors':        _repeatDonors,
        'donorFollowups':      _donorFollowups,
        'remarks':             _remarksCtrl.text.trim(),
      },
      auth: true,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      debugPrint('[Phase5] Collection report added: ${res['data']?['id']}');
      Navigator.of(context).pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to save report');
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
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.xmark, color: AppColors.primary, size: 20),
        ),
        middle: Text(
          'Add Collection Report',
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
          bloodBankName:       widget.visit.bloodBankName,
          visitType:           widget.visit.visitType.name,
          wholeBloodUnits:     _wholeBlood,
          plateletsUnits:      _platelets,
          plasmaUnits:         _plasma,
          packedRbcUnits:      _packedRbc,
          newDonorsRegistered: _newDonors,
          repeatDonors:        _repeatDonors,
          donorFollowups:      _donorFollowups,
          remarksController:   _remarksCtrl,
          documents:           const [],
          onWholeBloodChanged: (v) => setState(() => _wholeBlood = v),
          onPlateletsChanged:  (v) => setState(() => _platelets = v),
          onPlasmaChanged:     (v) => setState(() => _plasma = v),
          onPackedRbcChanged:  (v) => setState(() => _packedRbc = v),
          onNewDonorsChanged:  (v) => setState(() => _newDonors = v),
          onRepeatDonorsChanged:(v) => setState(() => _repeatDonors = v),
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
