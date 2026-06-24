import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tp_expense_model.dart';

class ExpenseApprovalsView extends StatelessWidget {
  final List<TpExpenseModel> expenses;
  final String? statusFilter;
  final String dateFrom;
  final String dateTo;
  final String search;
  final TpExpenseModel? selected;
  final Set<int> checkedIds;
  final bool isLoading;
  final bool isLoadMore;
  final bool isActing;
  final bool hasMore;
  final String? error;
  final bool isManager;
  final int roleId;

  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TpExpenseModel> onSelect;
  final VoidCallback onClosePanel;
  final Function({
    required int id,
    required String status,
    String? remarks,
    Map<String, dynamic>? lineItemStatuses,
  }) onSubmitReview;
  final VoidCallback onLoadMore;
  final Future<void> Function() onRefresh;

  const ExpenseApprovalsView({
    super.key,
    required this.expenses,
    this.statusFilter,
    required this.dateFrom,
    required this.dateTo,
    required this.search,
    this.selected,
    required this.checkedIds,
    required this.isLoading,
    required this.isLoadMore,
    required this.isActing,
    required this.hasMore,
    this.error,
    required this.isManager,
    required this.roleId,
    required this.onStatusChanged,
    required this.onSearchChanged,
    required this.onSelect,
    required this.onClosePanel,
    required this.onSubmitReview,
    required this.onLoadMore,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        title: Text('Expense Approvals', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.refresh, size: 20),
            onPressed: onRefresh,
          ),
        ],
      ),
      body: Row(
        children: [
          // List side
          Expanded(
            flex: isWide ? 4 : 10,
            child: Column(
              children: [
                _buildFilters(),
                Expanded(child: _buildList()),
              ],
            ),
          ),
          // Detail side (if wide)
          if (isWide && selected != null)
            Expanded(
              flex: 6,
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: AppColors.separator)),
                  color: Colors.white,
                ),
                child: _DetailPanel(
                  expense: selected!,
                  isActing: isActing,
                  roleId: roleId,
                  onSubmit: onSubmitReview,
                  onClose: onClosePanel,
                ),
              ),
            ),
        ],
      ),
      // Detail overlay (if NOT wide)
      bottomSheet: (!isWide && selected != null)
          ? Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: _DetailPanel(
                expense: selected!,
                isActing: isActing,
                roleId: roleId,
                onSubmit: onSubmitReview,
                onClose: onClosePanel,
              ),
            )
          : null,
    );
  }

  Widget _buildFilters() {
    final filters = [null, 'pending', 'approved', 'rejected', 'flagged'];
    final labels = ['All', 'Pending', 'Approved', 'Rejected', 'Flagged'];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final sel = statusFilter == filters[i];
                return GestureDetector(
                  onTap: () => onStatusChanged(filters[i]),
                  child: Chip(
                    label: Text(labels[i],
                        style: TextStyle(
                          color: sel ? Colors.white : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                        )),
                    backgroundColor: sel ? AppColors.primary : AppColors.appleGray6,
                    padding: EdgeInsets.zero,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (isLoading && expenses.isEmpty) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(child: Text(error!, style: const TextStyle(color: AppColors.danger)));
    }
    if (expenses.isEmpty) {
      return const Center(child: Text('No expenses to review'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: expenses.length + (hasMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        if (i == expenses.length) {
          onLoadMore();
          return const Center(child: CupertinoActivityIndicator());
        }
        final exp = expenses[i];
        final isSelected = selected?.id == exp.id;
        return _ExpenseApprovalCard(
          expense: exp,
          isSelected: isSelected,
          onTap: () => onSelect(exp),
        );
      },
    );
  }
}

class _ExpenseApprovalCard extends StatelessWidget {
  final TpExpenseModel expense;
  final bool isSelected;
  final VoidCallback onTap;

  const _ExpenseApprovalCard({
    required this.expense,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final statusColor = switch (expense.status) {
      TpExpenseStatus.approved => AppColors.success,
      TpExpenseStatus.rejected => AppColors.danger,
      TpExpenseStatus.pending => AppColors.warning,
      TpExpenseStatus.flagged => AppColors.indigo,
      TpExpenseStatus.partially_approved => AppColors.purple,
      TpExpenseStatus.processed => AppColors.teal,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.05) : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.separator, width: isSelected ? 2 : 1),
          boxShadow: const [
            BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Left colour bar ───────────────────────────────────
              Container(
                width: 4,
                color: statusColor,
              ),
              // ── Card content ──────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                expense.userName ?? 'Agent Name',
                                style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ReviewPill(prefix: 'MGR', status: expense.managerStatus),
                            const SizedBox(width: 4),
                            _ReviewPill(prefix: 'CA', status: expense.caStatus),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(DateFormat('d MMM yyyy').format(expense.expenseDate),
                                style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                            if (expense.travelMode != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                  width: 3,
                                  height: 3,
                                  decoration:
                                      const BoxDecoration(shape: BoxShape.circle, color: AppColors.textTertiary)),
                              const SizedBox(width: 8),
                              Text(expense.travelMode!,
                                  style: AppTypography.caption
                                      .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 10)),
                            ],
                          ],
                        ),
                        if (expense.odometerStart != null && expense.odometerEnd != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${expense.odometerStart?.toStringAsFixed(0)} ➔ ${expense.odometerEnd?.toStringAsFixed(0)} KM (${(expense.odometerEnd! - expense.odometerStart!).toStringAsFixed(1)} KM Travelled)',
                            style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textPrimary),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Claim',
                                    style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                                Text('₹${fmt.format(expense.totalPrice)}',
                                    style: AppTypography.subheadline
                                        .copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
                              ],
                            ),
                            if (expense.odometerStartPhotoUrl != null ||
                                expense.odometerEndPhotoUrl != null ||
                                expense.documents.any((d) => d.attachmentType == 6 || d.attachmentType == 7) ||
                                (expense.lodging > 0 && expense.lodgingAttachmentUrl != null))
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (expense.odometerStartPhotoUrl != null)
                                    _SmallThumb(url: ApiService.fullUrl(expense.odometerStartPhotoUrl!), label: 'Start')
                                  else if (expense.documents.any((d) => d.attachmentType == 6))
                                    _SmallThumb(
                                        url: ApiService.fullUrl(
                                            expense.documents.firstWhere((d) => d.attachmentType == 6).attachmentUrl),
                                        label: 'Odo'),
                                  const SizedBox(width: 4),
                                  if (expense.odometerEndPhotoUrl != null)
                                    _SmallThumb(url: ApiService.fullUrl(expense.odometerEndPhotoUrl!), label: 'End')
                                  else if (expense.documents.where((d) => d.attachmentType == 6).length > 1)
                                    _SmallThumb(
                                        url: ApiService.fullUrl(expense.documents
                                            .where((d) => d.attachmentType == 6)
                                            .elementAt(1)
                                            .attachmentUrl),
                                        label: 'End'),
                                  if (expense.travelTicketUrl != null) ...[
                                    const SizedBox(width: 4),
                                    _SmallThumb(url: ApiService.fullUrl(expense.travelTicketUrl!), label: 'Ticket'),
                                  ] else if (expense.documents.any((d) => d.attachmentType == 7)) ...[
                                    const SizedBox(width: 4),
                                    _SmallThumb(
                                        url: ApiService.fullUrl(
                                            expense.documents.firstWhere((d) => d.attachmentType == 7).attachmentUrl),
                                        label: 'Ticket'),
                                  ],
                                  if (expense.lodging > 0 && expense.lodgingAttachmentUrl != null) ...[
                                    const SizedBox(width: 4),
                                    _SmallThumb(
                                        url: ApiService.fullUrl(expense.lodgingAttachmentUrl!), label: 'Receipt'),
                                  ],
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewPill extends StatelessWidget {
  final String prefix;
  final String? status;

  const _ReviewPill({required this.prefix, required this.status});

  Color get _color {
    switch (status?.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.danger;
      case 'flagged':
        return AppColors.indigo;
      case 'partially_approved':
        return AppColors.purple;
      default:
        return AppColors.warning;
    }
  }

  String get _label {
    final s = status?.toUpperCase() ?? 'PENDING';
    return '$prefix: $s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _color.withOpacity(0.3)),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: _color,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class _DetailPanel extends StatefulWidget {
  final TpExpenseModel expense;
  final bool isActing;
  final int roleId;
  final Function({
    required int id,
    required String status,
    String? remarks,
    Map<String, dynamic>? lineItemStatuses,
  }) onSubmit;
  final VoidCallback onClose;

  const _DetailPanel({
    required this.expense,
    required this.isActing,
    required this.roleId,
    required this.onSubmit,
    required this.onClose,
  });

  @override
  State<_DetailPanel> createState() => _DetailPanelState();
}

class _DetailPanelState extends State<_DetailPanel> {
  late Map<String, String> _itemStatuses;
  final TextEditingController _remarksCtrl = TextEditingController();

  // Image upload state
  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _selectedImages = [];
  bool _isUploadingImages = false;

  // Only roles 18 and 19 can upload approval images
  bool get _canUploadApprovalImages => [18, 19].contains(widget.roleId);

  @override
  void initState() {
    super.initState();
    _initStatuses();
  }

  @override
  void didUpdateWidget(_DetailPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expense.id != widget.expense.id) {
      _initStatuses();
    }
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  void _initStatuses() {
    _itemStatuses = {};
    // Default to approved for all non-zero items if not already set
    final items = ['food', 'convention', 'tel_fax', 'lodging', 'sundry', 'fuel'];
    for (final item in items) {
      final val = _getValue(item);
      if (val > 0) {
        _itemStatuses[item] = widget.expense.lineItemStatuses[item] ?? 'approved';
      }
    }
    _remarksCtrl.text = widget.expense.managerRemarks ?? '';
  }

  double _getValue(String key) {
    return switch (key) {
      'food' => widget.expense.food,
      'convention' => widget.expense.convention,
      'tel_fax' => widget.expense.telFax,
      'lodging' => widget.expense.lodging,
      'sundry' => widget.expense.sundry,
      'fuel' => widget.expense.fuelAmount ?? 0,
      _ => 0.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.systemBackground,
          child: Row(
            children: [
              const Icon(CupertinoIcons.doc_text, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expense Review', style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold)),
                    Text('ID: #${widget.expense.id} · ${widget.expense.userName}', style: AppTypography.caption),
                  ],
                ),
              ),
              IconButton(onPressed: widget.onClose, icon: const Icon(CupertinoIcons.xmark)),
            ],
          ),
        ),
        // Content
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if ([1, 2, 6, 18, 19].contains(widget.roleId)) ...[
                _buildEvidenceSection(),
                const SizedBox(height: 24),
              ],
              Text('Line Items',
                  style: AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              ...['food', 'fuel', 'convention', 'tel_fax', 'lodging', 'sundry']
                  .where((k) => _getValue(k) > 0)
                  .map((k) => _buildLineItem(k, _getValue(k), fmt)),
              const SizedBox(height: 24),
              Text('Approval Remarks',
                  style: AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              if ([1, 2, 6, 18, 19].contains(widget.roleId))
                CupertinoTextField(
                  controller: _remarksCtrl,
                  placeholder: 'Add remarks for the agent...',
                  maxLines: 3,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.appleGray6.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _remarksCtrl.text.isNotEmpty ? _remarksCtrl.text : 'No remarks provided.',
                    style: AppTypography.body
                        .copyWith(color: _remarksCtrl.text.isNotEmpty ? AppColors.textPrimary : AppColors.textTertiary),
                  ),
                ),
              const SizedBox(height: 24),
              if (widget.expense.documents.isNotEmpty) ...[
                Text('Attachments',
                    style:
                        AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 140,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.expense.documents.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final doc = widget.expense.documents[i];
                      final url = doc.attachmentUrl.toLowerCase();
                      final isImage = url.endsWith('.jpg') ||
                          url.endsWith('.jpeg') ||
                          url.endsWith('.png') ||
                          url.endsWith('.gif') ||
                          url.endsWith('.webp');

                      return GestureDetector(
                        onTap: () {
                          // Preview image or document
                          showDialog(
                            context: context,
                            builder: (ctx) => Dialog(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isImage)
                                      Image.network(
                                        doc.attachmentUrl,
                                        height: 300,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            Icon(CupertinoIcons.photo, size: 80, color: AppColors.textSecondary),
                                      )
                                    else
                                      const Icon(CupertinoIcons.doc, size: 80, color: AppColors.textSecondary),
                                    const SizedBox(height: 12),
                                    Text(doc.typeLabel,
                                        style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold)),
                                    if (doc.fileName != null) ...[
                                      const SizedBox(height: 4),
                                      Text(doc.fileName!, style: AppTypography.caption),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: 100,
                                decoration: BoxDecoration(
                                  color: AppColors.appleGray6,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.separator),
                                ),
                                child: isImage
                                    ? Image.network(
                                        ApiService.fullUrl(doc.attachmentUrl),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            Icon(CupertinoIcons.photo, color: AppColors.textSecondary),
                                      )
                                    : const Icon(CupertinoIcons.doc, color: AppColors.textSecondary),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                doc.typeLabel,
                                textAlign: TextAlign.center,
                                style: AppTypography.caption.copyWith(fontSize: 10),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        // Upload images for approval (only for roles 18, 19)
        if (_canUploadApprovalImages)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Approval Documents',
                    style:
                        AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                // Selected images preview
                if (_selectedImages.isNotEmpty) ...[
                  SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedImages.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        return Stack(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.inputBorder),
                              ),
                              child: Image.file(
                                File(_selectedImages[i].path),
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => _selectedImages.removeAt(i)),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                // Pick button
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: _isUploadingImages ? AppColors.textTertiary : AppColors.primary.withOpacity(0.1),
                  onPressed: _isUploadingImages ? null : _pickApprovalImage,
                  child: Text(
                    _isUploadingImages ? 'Uploading...' : '+ Add Approval Images',
                    style: TextStyle(
                      color: _isUploadingImages ? Colors.white : AppColors.primary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Footer Actions
        // Footer Actions
        if ([1, 2, 6, 18, 19].contains(widget.roleId))
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.separator)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    color: AppColors.danger,
                    padding: EdgeInsets.zero,
                    onPressed: (widget.isActing || _isUploadingImages) ? null : () => _submit('rejected'),
                    child: (widget.isActing || _isUploadingImages)
                        ? const CupertinoActivityIndicator(color: Colors.white)
                        : const Text('Reject All'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CupertinoButton(
                    color: AppColors.primary,
                    padding: EdgeInsets.zero,
                    onPressed: (widget.isActing || _isUploadingImages) ? null : () => _submit('partially_approved'),
                    child: (widget.isActing || _isUploadingImages)
                        ? const CupertinoActivityIndicator(color: Colors.white)
                        : const Text('Submit Review'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _pickApprovalImage() async {
    try {
      final images = await _imagePicker.pickMultiImage(imageQuality: 85);
      if (images.isNotEmpty) {
        setState(() => _selectedImages.addAll(images));
      }
    } catch (e) {
      _showError('Failed to pick images: $e');
    }
  }

  void _showError(String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [CupertinoDialogAction(child: const Text('OK'), onPressed: () => Navigator.pop(context))],
      ),
    );
  }

  Widget _buildEvidenceSection() {
    final images = <Map<String, String>>[];
    if (widget.expense.odometerStartPhotoUrl != null) {
      images.add({'url': ApiService.fullUrl(widget.expense.odometerStartPhotoUrl!), 'label': 'Odometer (Start)'});
    }
    if (widget.expense.odometerEndPhotoUrl != null) {
      images.add({'url': ApiService.fullUrl(widget.expense.odometerEndPhotoUrl!), 'label': 'Odometer (End)'});
    }
    if (widget.expense.travelTicketUrl != null) {
      images.add({'url': ApiService.fullUrl(widget.expense.travelTicketUrl!), 'label': 'Travel Ticket'});
    }
    if (widget.expense.lodging > 0 && widget.expense.lodgingAttachmentUrl != null) {
      images.add({'url': ApiService.fullUrl(widget.expense.lodgingAttachmentUrl!), 'label': 'Lodging Receipt'});
    }

    // Also include any odometer/ticket images from documents if they aren't duplicates
    for (final doc in widget.expense.documents) {
      if (doc.attachmentType == 6 || doc.attachmentType == 7) {
        final fullUrl = ApiService.fullUrl(doc.attachmentUrl);
        if (!images.any((img) => img['url'] == fullUrl)) {
          images.add({'url': fullUrl, 'label': doc.typeLabel});
        }
      }
    }

    final hasFuel = widget.expense.fuelAmount != null && widget.expense.fuelAmount! > 0;

    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Field Evidence',
            style: AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
        if (hasFuel) ...[
          const SizedBox(height: 4),
          Text(
            'Odometer: ${widget.expense.odometerStart?.toStringAsFixed(0) ?? "0"} ➔ ${widget.expense.odometerEnd?.toStringAsFixed(0) ?? "0"} KM '
            '(${((widget.expense.odometerEnd ?? 0) - (widget.expense.odometerStart ?? 0)).toStringAsFixed(1)} KM travelled)',
            style: AppTypography.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final img = images[i];
              return Column(
                children: [
                  GestureDetector(
                    onTap: () => _showImagePreview(img['url']!, img['label']!),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.appleGray6,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                        ],
                      ),
                      clipBehavior: Clip.hardEdge,
                      child: Image.network(
                        img['url']!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(child: Icon(CupertinoIcons.photo, size: 40)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(img['label']!, style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600, fontSize: 10)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  void _showImagePreview(String url, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.center,
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Container(color: Colors.black54),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.7,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        padding: const EdgeInsets.all(40),
                        color: Colors.white,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.exclamationmark_triangle, color: AppColors.danger, size: 40),
                            SizedBox(height: 12),
                            Text('Failed to load image'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text(title, style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Success'),
        content: Text(message),
        actions: [CupertinoDialogAction(child: const Text('OK'), onPressed: () => Navigator.pop(context))],
      ),
    );
  }

  Future<void> _uploadApprovalImages() async {
    if (_selectedImages.isEmpty) return;

    setState(() => _isUploadingImages = true);
    int uploadCount = 0;
    try {
      for (final image in _selectedImages) {
        final imageBytes = await image.readAsBytes();
        final uploadRes = await ApiService.uploadTeFile(
          imageBytes,
          'approval_${DateTime.now().millisecondsSinceEpoch}_${_selectedImages.indexOf(image)}.jpg',
        );

        if (uploadRes['success'] != true) {
          if (mounted) {
            setState(() => _isUploadingImages = false);
            _showError('Failed to upload image: ${uploadRes['error']}');
          }
          return;
        }

        // Add document to expense
        final docRes = await ApiService.post(
          '/tp-expenses/${widget.expense.id}/documents',
          {
            'attachmentType': 3, // Approval document
            'attachmentUrl': uploadRes['url'],
            'fileName': image.name,
          },
          auth: true,
        );

        if (docRes['success'] != true) {
          if (mounted) {
            setState(() => _isUploadingImages = false);
            _showError('Failed to save document: ${docRes['error']}');
          }
          return;
        }
        uploadCount++;
      }

      if (mounted) {
        setState(() {
          _isUploadingImages = false;
          _selectedImages.clear();
        });
        _showSuccess('$uploadCount image(s) uploaded successfully');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingImages = false);
        _showError('Upload error: $e');
      }
    }
  }

  Widget _buildLineItem(String key, double val, NumberFormat fmt) {
    final status = _itemStatuses[key] ?? 'approved';
    final label = switch (key) {
      'food' => 'Food Allowance',
      'convention' => 'Convention',
      'tel_fax' => 'Telephone / Fax',
      'lodging' => 'Lodging',
      'sundry' => 'Sundry / Misc',
      'fuel' => 'Fuel Claim',
      _ => key,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.appleGray6.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600)),
              Text('₹${fmt.format(val)}', style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          if ([1, 2, 6, 18, 19].contains(widget.roleId))
            Row(
              children: [
                _ToggleBtn(
                    label: 'Approve',
                    isSelected: status == 'approved',
                    color: AppColors.success,
                    onTap: () => setState(() => _itemStatuses[key] = 'approved')),
                const SizedBox(width: 8),
                _ToggleBtn(
                    label: 'Flag',
                    isSelected: status == 'flagged',
                    color: AppColors.indigo,
                    onTap: () => setState(() => _itemStatuses[key] = 'flagged')),
                const SizedBox(width: 8),
                _ToggleBtn(
                    label: 'Reject',
                    isSelected: status == 'rejected',
                    color: AppColors.danger,
                    onTap: () => setState(() => _itemStatuses[key] = 'rejected')),
              ],
            )
          else
            Row(
              children: [
                _StatusBadge(
                  label: status.toUpperCase(),
                  color: switch (status) {
                    'approved' => AppColors.success,
                    'rejected' => AppColors.danger,
                    'flagged' => AppColors.indigo,
                    _ => AppColors.warning,
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _submit(String overallStatus) async {
    // Upload approval images first if any selected
    if (_selectedImages.isNotEmpty) {
      await _uploadApprovalImages();
      // If error occurred, _uploadApprovalImages will show error and return early
      if (_selectedImages.isNotEmpty) return; // Still has items = upload failed
    }

    // Determine overall status based on items
    String finalStatus = overallStatus;
    if (overallStatus != 'rejected') {
      final allApproved = _itemStatuses.values.every((v) => v == 'approved');
      final anyRejected = _itemStatuses.values.any((v) => v == 'rejected');
      final anyFlagged = _itemStatuses.values.any((v) => v == 'flagged');

      if (allApproved) {
        finalStatus = 'approved';
      } else if (anyFlagged) {
        finalStatus = 'flagged';
      } else if (anyRejected) {
        finalStatus = 'partially_approved';
      }
    }

    widget.onSubmit(
      id: widget.expense.id,
      status: finalStatus,
      remarks: _remarksCtrl.text.trim(),
      lineItemStatuses: _itemStatuses,
    );
  }
}

class _ToggleBtn extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _ToggleBtn({required this.label, required this.isSelected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: isSelected ? color : AppColors.separator),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ),
      ),
    );
  }
}

class _SmallThumb extends StatelessWidget {
  final String url;
  final String label;
  const _SmallThumb({required this.url, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.separator),
          ),
          clipBehavior: Clip.hardEdge,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(CupertinoIcons.photo, size: 12),
          ),
        ),
        const SizedBox(height: 1),
        Text(label, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
      ],
    );
  }
}
