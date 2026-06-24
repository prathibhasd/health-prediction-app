import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/blood_bank_dropdown.dart';
import 'widgets/city_dropdown.dart';
import 'widgets/pending_documents_dropdown.dart';

/// Shared add-plan form.
/// [agent]       — the field agent this plan is being created for.
/// [planType]    — collection | sourcing | both
/// [initialDate] — pre-filled date from the calendar picker.
///
/// Field layout:
///   Collection / Both : Blood Bank, Quantity, Visit Time, Pending Docs, Remarks
///   Sourcing          : Sourcing City (searchable), Remarks
class AddTourPlanView extends StatefulWidget {
  final TourPlanType planType;
  final AgentModel agent;
  final DateTime? initialDate;
  final bool isDialog;
  final VoidCallback onSaved;
  final VoidCallback? onCancel;

  const AddTourPlanView({
    super.key,
    required this.planType,
    required this.agent,
    required this.onSaved,
    this.initialDate,
    this.isDialog = false,
    this.onCancel,
  });

  @override
  State<AddTourPlanView> createState() => _AddTourPlanViewState();
}

class _AddTourPlanViewState extends State<AddTourPlanView> {
  // ── Shared ────────────────────────────────────────────────────────────────
  DateTime? _selectedDate;
  bool _isSaving = false;
  bool _isSunday = false;
  bool _requestingException = false;
  String? _exceptionApprovalStatus; // null, PENDING, APPROVED, REJECTED
  final Map<String, String?> _errors = {};
  final _remarksController = TextEditingController();
  final _approvalRemarksController = TextEditingController();

  // ── Collection / Both fields ──────────────────────────────────────────────
  BloodBankModel? _selectedBank;
  List<BloodBankModel> _bloodBanks = [];
  bool _isLoadingBanks = false;
  final _quantityController = TextEditingController();
  TimeOfDay? _visitTime;
  List<PendingDocumentModel> _allPendingDocs = [];
  List<PendingDocumentModel> _selectedPendingDocs = [];
  bool _isLoadingDocs = false;

  // ── Sourcing fields ───────────────────────────────────────────────────────
  CityModel? _selectedCity;
  List<CityModel> _cities = [];
  bool _isLoadingCities = false;

  bool get _isCollection => widget.planType != TourPlanType.sourcing;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (_isCollection) {
      _loadBloodBanks();
      _loadPendingDocs();
    } else {
      _loadCities();
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _quantityController.dispose();
    _approvalRemarksController.dispose();
    super.dispose();
  }

  // ── API loaders ───────────────────────────────────────────────────────────

  Future<void> _loadBloodBanks() async {
    setState(() => _isLoadingBanks = true);
    final res = await ApiService.get('/blood-banks');
    if (!mounted) return;
    if (res['success'] == true) {
      final list = (res['data'] as List? ?? []).map((j) => BloodBankModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _bloodBanks = list;
        _isLoadingBanks = false;
      });
    } else {
      setState(() => _isLoadingBanks = false);
    }
  }

  Future<void> _loadPendingDocs() async {
    setState(() => _isLoadingDocs = true);
    final res = await ApiService.getPendingDocuments();
    if (!mounted) return;
    if (res['success'] == true) {
      final list =
          (res['data'] as List? ?? []).map((j) => PendingDocumentModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _allPendingDocs = list;
        _isLoadingDocs = false;
      });
    } else {
      setState(() => _isLoadingDocs = false);
    }
  }

  Future<void> _loadCities() async {
    setState(() => _isLoadingCities = true);
    final res = await ApiService.getAllCities();
    if (!mounted) return;
    if (res['success'] == true) {
      final list = (res['data'] as List? ?? []).map((j) => CityModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _cities = list;
        _isLoadingCities = false;
      });
    } else {
      setState(() => _isLoadingCities = false);
    }
  }

  // ── Validation ────────────────────────────────────────────────────────────

  bool _validate() {
    final errs = <String, String?>{};
    if (_selectedDate == null) errs['date'] = 'Please select a date';
    if (_selectedDate != null) {
      final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
      final picked = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      if (picked.isBefore(today)) {
        errs['date'] = 'Date must be today or a future date';
      }
      // Update Sunday flag
      _isSunday = _isSundayDate(_selectedDate!);
    }
    if (_isCollection) {
      if (_selectedBank == null) errs['bank'] = 'Please select a blood bank';
      if (_quantityController.text.trim().isEmpty) errs['quantity'] = 'Please enter quantity';
    } else {
      if (_selectedCity == null) errs['city'] = 'Please select a city';
    }
    setState(() => _errors.addAll(errs));
    return errs.isEmpty;
  }

  // ── Helper: Check if date is Sunday ───────────────────────────────────────
  bool _isSundayDate(DateTime date) {
    return date.weekday == DateTime.sunday; // 7 = Sunday
  }

  // ── Request Sunday Approval ───────────────────────────────────────────────
  Future<void> _requestSundayApproval() async {
    if (_selectedDate == null || !_isSundayDate(_selectedDate!)) return;

    setState(() => _requestingException = true);
    final dateStr =
        '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';

    // First, save the plan normally
    _errors.clear();
    if (!_validate()) {
      setState(() => _requestingException = false);
      return;
    }

    final dateStrForSave = dateStr;
    final body = <String, dynamic>{
      'agentId': widget.agent.id,
      'planDate': dateStrForSave,
      'tourPlanType': widget.planType == TourPlanType.sourcing ? 2 : (widget.planType == TourPlanType.both ? 3 : 1),
      'remarks': _remarksController.text.trim(),
    };

    if (_isCollection) {
      body['bloodBankId'] = _selectedBank!.id;
      body['bloodBankName'] = _selectedBank!.name;
      body['city'] = _selectedBank!.city;
      if (_quantityController.text.trim().isNotEmpty) {
        body['quantity'] = int.tryParse(_quantityController.text.trim());
      }
      if (_visitTime != null) {
        final hh = _visitTime!.hour.toString().padLeft(2, '0');
        final mm = _visitTime!.minute.toString().padLeft(2, '0');
        body['planTime'] = '$hh:$mm';
      }
    } else {
      body['city'] = _selectedCity!.name;
      body['sourcingCityId'] = _selectedCity!.id;
      body['bloodBankName'] = _selectedCity!.name;
    }

    final res = await ApiService.post('/tour-plans', body, auth: true);

    if (!mounted) return;

    if (res['success'] == true) {
      final planId = res['data']?['id'];

      // Now request exception approval
      if (planId != null) {
        final approvalRes = await ApiService.post(
          '/tour-plans/$planId/request-sunday-approval',
          {'remarks': _approvalRemarksController.text.trim()},
          auth: true,
        );

        if (!mounted) return;

        if (approvalRes['success'] == true) {
          setState(() => _exceptionApprovalStatus = 'PENDING');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Plan saved. Awaiting approval from Head PS and COO.'), duration: Duration(seconds: 3)),
          );
          setState(() => _requestingException = false);
          widget.onSaved();
        } else {
          setState(() => _errors['save'] = approvalRes['error'] ?? 'Failed to request approval');
          setState(() => _requestingException = false);
        }
      }
    } else {
      setState(() => _errors['save'] = res['error'] ?? 'Failed to save plan');
      setState(() => _requestingException = false);
    }
  }

  // ── Save ──────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    _errors.clear();

    // If it's Sunday, don't allow direct save - user must request exception
    if (_selectedDate != null && _isSundayDate(_selectedDate!)) {
      setState(() => _isSunday = true);
      return;
    }

    if (!_validate()) return;
    setState(() => _isSaving = true);

    final dateStr =
        '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';

    // Field names must match the backend POST /tour-plans handler exactly.
    final body = <String, dynamic>{
      'agentId': widget.agent.id,
      'planDate': dateStr,
      'tourPlanType': widget.planType == TourPlanType.sourcing ? 2 : (widget.planType == TourPlanType.both ? 3 : 1),
      'remarks': _remarksController.text.trim(),
    };

    if (_isCollection) {
      body['bloodBankId'] = _selectedBank!.id;
      body['bloodBankName'] = _selectedBank!.name;
      body['city'] = _selectedBank!.city;
      if (_quantityController.text.trim().isNotEmpty) {
        body['quantity'] = int.tryParse(_quantityController.text.trim());
      }
      if (_visitTime != null) {
        final hh = _visitTime!.hour.toString().padLeft(2, '0');
        final mm = _visitTime!.minute.toString().padLeft(2, '0');
        body['planTime'] = '$hh:$mm';
      }
    } else {
      body['city'] = _selectedCity!.name;
      body['sourcingCityId'] = _selectedCity!.id;
      // bloodBankName is required by backend — use city name for sourcing
      body['bloodBankName'] = _selectedCity!.name;
    }

    final res = await ApiService.post('/tour-plans', body, auth: true);

    if (!mounted) return;

    // If plan saved and pending docs selected, save them separately
    if (res['success'] == true && _selectedPendingDocs.isNotEmpty) {
      final newPlanId = res['data']?['id']?.toString();
      if (newPlanId != null) {
        await ApiService.post(
          '/tour-plans/$newPlanId/pending-docs',
          {
            'pendingDocumentIds': _selectedPendingDocs.map((d) => int.tryParse(d.id) ?? d.id).toList(),
          },
          auth: true,
        );
      }
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      widget.onSaved();
    } else {
      setState(() => _errors['save'] = res['error'] ?? 'Failed to save plan');
    }
  }

  // ── Date picker ───────────────────────────────────────────────────────────

  void _pickDate() {
    if (widget.isDialog) {
      _showInlineDatePicker();
    } else {
      _showBottomSheetDatePicker();
    }
  }

  void _showBottomSheetDatePicker() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => _CalendarPicker(
        selectedDate: _selectedDate,
        onDateSelected: (date) {
          if (mounted) {
            setState(() => _selectedDate = date);
          }
          Navigator.pop(context);
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }

  void _showInlineDatePicker() async {
    await showDialog(
      context: context,
      builder: (_) => _CalendarPicker(
        selectedDate: _selectedDate,
        onDateSelected: (date) {
          if (mounted) {
            setState(() => _selectedDate = date);
          }
          Navigator.pop(context);
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }

  // ── Time picker ───────────────────────────────────────────────────────────

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _visitTime ?? TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _visitTime = picked);
  }

  // ── Pending documents sheet ───────────────────────────────────────────────

  // Pending documents are now handled by the dropdown widget

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final typeColor = widget.planType == TourPlanType.sourcing
        ? AppColors.warning
        : (widget.planType == TourPlanType.both ? AppColors.danger : AppColors.primary);
    final typeLabel = widget.planType == TourPlanType.sourcing
        ? 'Sourcing'
        : (widget.planType == TourPlanType.both ? 'Both' : 'Collection');

    return Padding(
      padding: EdgeInsets.fromLTRB(20, widget.isDialog ? 12 : 20, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Agent banner ──
          _AgentBanner(agent: widget.agent),
          const SizedBox(height: 16),

          // ── Plan type chip ──
          Row(
            children: [
              const Text('Plan Type',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  )),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(typeLabel,
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: typeColor,
                    )),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Date picker ──
          const _FieldLabel(label: 'Tour Plan Date'),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _pickDate,
            child: _InputBox(
              hasError: _errors['date'] != null,
              child: Row(
                children: [
                  const Icon(CupertinoIcons.calendar, size: 17, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    _selectedDate == null
                        ? 'Select date'
                        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 15,
                      color: _selectedDate == null ? AppColors.textTertiary : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_errors['date'] != null) _ErrorText(_errors['date']!),
          const SizedBox(height: 16),

          // ── Collection / Both specific fields ──
          if (_isCollection) ...[
            // Blood Bank
            const _FieldLabel(label: 'Blood Bank', required: true),
            const SizedBox(height: 6),
            BloodBankDropdown(
              items: _bloodBanks,
              selectedItem: _selectedBank,
              isLoading: _isLoadingBanks,
              errorText: _errors['bank'],
              onChanged: (bank) => setState(() {
                _selectedBank = bank;
                _errors.remove('bank');
              }),
            ),
            const SizedBox(height: 16),

            // Quantity
            const _FieldLabel(label: 'Quantity (bags)', required: true),
            const SizedBox(height: 6),
            _TextInput(
              controller: _quantityController,
              hint: 'Enter number of bags',
              keyboardType: TextInputType.number,
              hasError: _errors['quantity'] != null,
            ),
            if (_errors['quantity'] != null) _ErrorText(_errors['quantity']!),
            const SizedBox(height: 16),

            // Visit Time
            const _FieldLabel(label: 'Visit Time (24h)'),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: _pickTime,
              child: _InputBox(
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.clock, size: 17, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      _visitTime == null
                          ? 'Select time (HH:MM)'
                          : '${_visitTime!.hour.toString().padLeft(2, '0')}:${_visitTime!.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 15,
                        color: _visitTime == null ? AppColors.textTertiary : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Pending Documents
            const _FieldLabel(label: 'Pending Documents'),
            const SizedBox(height: 6),
            PendingDocumentsDropdown(
              items: _allPendingDocs,
              selectedItems: _selectedPendingDocs,
              isLoading: _isLoadingDocs,
              onChanged: (docs) => setState(() {
                _selectedPendingDocs = docs;
              }),
            ),
            const SizedBox(height: 16),
          ],

          // ── Sourcing specific fields ──
          if (!_isCollection) ...[
            const _FieldLabel(label: 'Sourcing City', required: true),
            const SizedBox(height: 6),
            CityDropdown(
              items: _cities,
              selectedItem: _selectedCity,
              isLoading: _isLoadingCities,
              errorText: _errors['city'],
              onChanged: (city) => setState(() {
                _selectedCity = city;
                _errors.remove('city');
              }),
            ),
            const SizedBox(height: 16),
          ],

          // ── Remarks (shared) ──
          const _FieldLabel(label: 'Remarks'),
          const SizedBox(height: 6),
          _TextInput(
            controller: _remarksController,
            hint: 'Optional remarks...',
            maxLines: 3,
          ),

          if (_errors['save'] != null) ...[
            const SizedBox(height: 8),
            _ErrorText(_errors['save']!),
          ],

          // ── Sunday Travel Warning ──
          if (_isSunday) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.warning, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(CupertinoIcons.info_circle, size: 18, color: AppColors.warning),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Sunday Travel Requires Approval',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Outstation travel on Sunday requires special approval from Head PS and COO. Click below to request exception approval.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  if (_exceptionApprovalStatus != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _exceptionApprovalStatus == 'APPROVED'
                            ? AppColors.success.withOpacity(0.1)
                            : _exceptionApprovalStatus == 'REJECTED'
                                ? AppColors.danger.withOpacity(0.1)
                                : AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _exceptionApprovalStatus == 'APPROVED'
                            ? '✓ Approved'
                            : _exceptionApprovalStatus == 'REJECTED'
                                ? '✗ Rejected'
                                : '⏳ Pending Approval',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _exceptionApprovalStatus == 'APPROVED'
                              ? AppColors.success
                              : _exceptionApprovalStatus == 'REJECTED'
                                  ? AppColors.danger
                                  : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // ── Buttons ──
          if (widget.isDialog)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: widget.onCancel,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Text('Cancel',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 15,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        )),
                  ),
                ),
                const SizedBox(width: 8),
                if (_isSunday)
                  _ExceptionButton(isSaving: _requestingException, onTap: _requestSundayApproval)
                else
                  _SaveButton(isSaving: _isSaving, onTap: _save),
              ],
            )
          else if (_isSunday)
            _ExceptionButton(isSaving: _requestingException, onTap: _requestSundayApproval)
          else
            _SaveButton(isSaving: _isSaving, onTap: _save),
        ],
      ),
    );
  }
}

// ── Exception Button Widget ───────────────────────────────────────────────────
class _ExceptionButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onTap;

  const _ExceptionButton({required this.isSaving, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      color: AppColors.warning,
      onPressed: isSaving ? null : onTap,
      child: isSaving
          ? const SizedBox(
              height: 20,
              width: 20,
              child: Center(
                child: SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            )
          : const Text('Request Exception',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              )),
    );
  }
}

// ── Shared small widgets ──────────────────────────────────────────────────────

class _AgentBanner extends StatelessWidget {
  final AgentModel agent;
  const _AgentBanner({required this.agent});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.person_fill, size: 14, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'For: ${agent.fullName}',
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            Text(
              agent.roleName,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
}

class _InputBox extends StatelessWidget {
  final Widget child;
  final bool hasError;
  const _InputBox({required this.child, this.hasError = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border: hasError ? Border.all(color: AppColors.danger, width: 1) : null,
        ),
        child: child,
      );
}

class _TextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool hasError;

  const _TextInput({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 15,
            color: AppColors.textTertiary,
          ),
          filled: true,
          fillColor: AppColors.systemBackground,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: hasError ? const BorderSide(color: AppColors.danger, width: 1) : BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: hasError ? const BorderSide(color: AppColors.danger, width: 1) : BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: hasError ? AppColors.danger : AppColors.primary, width: 1.5),
          ),
        ),
      );
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool required;
  const _FieldLabel({required this.label, this.required = false});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(
            label,
            style: AppTypography.footnote.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          if (required)
            const Text(
              ' *',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
        ],
      );
}

class _ErrorText extends StatelessWidget {
  final String text;
  const _ErrorText(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 12,
            color: AppColors.danger,
          ),
        ),
      );
}

class _SaveButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onTap;
  const _SaveButton({required this.isSaving, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isSaving ? null : onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        decoration: BoxDecoration(
          color: isSaving ? AppColors.primary.withOpacity(0.6) : AppColors.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(
          child: isSaving
              ? const CupertinoActivityIndicator(color: Colors.white)
              : const Text('Save Plan',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  )),
        ),
      ),
    );
  }
}

// ── Calendar Picker Widget ────────────────────────────────────────────────────

class _CalendarPicker extends StatefulWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final VoidCallback onCancel;

  const _CalendarPicker({
    required this.selectedDate,
    required this.onDateSelected,
    required this.onCancel,
  });

  @override
  State<_CalendarPicker> createState() => _CalendarPickerState();
}

class _CalendarPickerState extends State<_CalendarPicker> {
  late DateTime _currentMonth;
  late DateTime _selectedDate;
  late DateTime _tempDate;

  static const _blue = AppColors.primary;
  static const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate ?? DateTime.now();
    _tempDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    _currentMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    });
  }

  void _selectDay(DateTime d) {
    if (_isPastDate(d)) return;
    setState(() {
      _tempDate = DateTime(d.year, d.month, d.day);
    });
  }

  bool _isSelected(DateTime d) => d.year == _tempDate.year && d.month == _tempDate.month && d.day == _tempDate.day;

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  bool _isPastDate(DateTime date) {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    return date.isBefore(today);
  }

  String _monthLabel(DateTime m) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[m.month - 1]} ${m.year}';
  }

  Widget _buildCalendar(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final startWd = firstDay.weekday % 7; // 0 = Sunday

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Day headers
        Row(
          children: _days
              .map((d) => Expanded(
                    child: Center(
                      child: Text(d,
                          style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textTertiary,
                          )),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        // Grid
        ...() {
          final cells = <Widget>[];
          List<Widget> row = [];

          // Empty leading cells
          for (int i = 0; i < startWd; i++) {
            row.add(const Expanded(child: SizedBox(height: 40)));
          }

          for (int day = 1; day <= daysInMonth; day++) {
            final d = DateTime(month.year, month.month, day);
            final isSelected = _isSelected(d);
            final isToday = _isToday(d);
            final isPast = _isPastDate(d);

            row.add(Expanded(
              child: GestureDetector(
                onTap: isPast ? null : () => _selectDay(d),
                child: Container(
                  height: 40,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected ? _blue : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isToday && !isSelected ? Border.all(color: _blue, width: 1.5) : null,
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 13,
                        fontWeight: isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : isPast
                                ? AppColors.textTertiary.withOpacity(0.4)
                                : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ));

            if (row.length == 7) {
              cells.add(Row(children: row));
              cells.add(const SizedBox(height: 4));
              row = [];
            }
          }

          // Trailing empty cells
          if (row.isNotEmpty) {
            while (row.length < 7) {
              row.add(const Expanded(child: SizedBox(height: 40)));
            }
            cells.add(Row(children: row));
          }

          return cells;
        }(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String p2(int v) => v.toString().padLeft(2, '0');
    String fmtD(DateTime d) => '${p2(d.day)}/${p2(d.month)}/${d.year}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Select Date',
                            style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            )),
                        const SizedBox(height: 4),
                        Text(fmtD(_tempDate),
                            style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _blue,
                            )),
                      ],
                    ),
                  ),
                  // Nav buttons
                  _CalNavBtn(icon: CupertinoIcons.chevron_left, onTap: _prevMonth),
                  const SizedBox(width: 6),
                  _CalNavBtn(icon: CupertinoIcons.chevron_right, onTap: _nextMonth),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // ── Calendar ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Text(_monthLabel(_currentMonth),
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      )),
                  const SizedBox(height: 12),
                  _buildCalendar(_currentMonth),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Actions ───────────────────────────────────────────
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: widget.onCancel,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _blue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => widget.onDateSelected(_tempDate),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: _blue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalNavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CalNavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;
  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: '.SF Pro Text',
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}
