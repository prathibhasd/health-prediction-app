import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/visit_model.dart';

/// Three-step DCR workflow indicator: Draft → Submitted → Approved/Rejected.
/// Each step shows an icon, label and optional timestamp.
class DcrTimelineWidget extends StatelessWidget {
  final DCRStatus status;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final String? rejectedReason;

  const DcrTimelineWidget({
    super.key,
    required this.status,
    this.submittedAt,
    this.approvedAt,
    this.rejectedReason,
  });

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps();
    return Row(
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          _StepDot(step: steps[i]),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                color: i < status.step
                    ? AppColors.primary
                    : AppColors.separator,
              ),
            ),
        ],
      ],
    );
  }

  List<_Step> _buildSteps() {
    final isRejected = status == DCRStatus.rejected;
    return [
      const _Step(
        label: 'Draft',
        icon: CupertinoIcons.doc,
        filled: true, // always done if the visit exists
        color: AppColors.appleGray,
      ),
      _Step(
        label: 'Submitted',
        icon: CupertinoIcons.paperplane,
        filled: status.step >= 1,
        color: AppColors.primary,
        timestamp: submittedAt,
      ),
      _Step(
        label: isRejected ? 'Rejected' : 'Approved',
        icon: isRejected
            ? CupertinoIcons.xmark_circle_fill
            : CupertinoIcons.checkmark_seal_fill,
        filled: status.step >= 2,
        color: isRejected ? AppColors.danger : AppColors.success,
        timestamp: approvedAt,
        note: isRejected ? rejectedReason : null,
      ),
    ];
  }
}

class _Step {
  final String label;
  final IconData icon;
  final bool filled;
  final Color color;
  final DateTime? timestamp;
  final String? note;

  const _Step({
    required this.label,
    required this.icon,
    required this.filled,
    required this.color,
    this.timestamp,
    this.note,
  });
}

class _StepDot extends StatelessWidget {
  final _Step step;

  const _StepDot({required this.step});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: step.filled
                ? step.color
                : AppColors.separator,
            shape: BoxShape.circle,
          ),
          child: Icon(
            step.icon,
            size: 15,
            color: step.filled ? Colors.white : AppColors.textTertiary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          step.label,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: step.filled ? step.color : AppColors.textTertiary,
          ),
        ),
        if (step.timestamp != null)
          Text(
            _fmt(step.timestamp!),
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 9,
              color: AppColors.textTertiary,
            ),
          ),
      ],
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
