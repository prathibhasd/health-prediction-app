import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/visit_model.dart';
import '../../url_api.dart';
import '../../views/manage_visits/manage_visits_detail_view.dart';

/// State controller for the Visit Detail screen.
/// Receives [VisitModel] via GoRouter extra; owns submit/delete state.
class ManageVisitsDetailPage extends StatefulWidget {
  final VisitModel visit;

  const ManageVisitsDetailPage({super.key, required this.visit});

  @override
  State<ManageVisitsDetailPage> createState() =>
      _ManageVisitsDetailPageState();
}

class _ManageVisitsDetailPageState
    extends State<ManageVisitsDetailPage> {
  late VisitModel _visit;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _visit = widget.visit;
  }

  Future<void> _handleSubmitDcr() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final dateStr = DateFormat('yyyy-MM-dd').format(_visit.visitDate);
    final res = await ApiService.post(
      UrlApi.reportVisitsDcrSubmit,
      {'date': dateStr},
      auth: true,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      setState(() {
        _visit = _visit.copyWith(
          dcrStatus: DCRStatus.submitted,
          submittedAt: DateTime.now(),
        );
        _isSubmitting = false;
      });
    } else {
      setState(() => _isSubmitting = false);
      showCupertinoDialog<void>(
        context: context,
        builder: (_) => CupertinoAlertDialog(
          title: const Text('Error'),
          content: Text(res['error']?.toString() ?? 'Failed to submit DCR'),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }
  }

  void _handleEditDcr() {
    context.pushNamed(
      'dcrEdit',
      pathParameters: {'visitId': _visit.id},
      extra: _visit,
    );
  }

  void _handleDeleteVisit() {
    // In production: call API then pop.
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ManageVisitsDetailView(
      visit: _visit,
      isSubmitting: _isSubmitting,
      onEditDcr: _handleEditDcr,
      onSubmitDcr: _visit.dcrStatus == DCRStatus.draft
          ? _handleSubmitDcr
          : null,
      onDeleteVisit: _visit.dcrStatus == DCRStatus.draft
          ? _handleDeleteVisit
          : null,
    );
  }
}
