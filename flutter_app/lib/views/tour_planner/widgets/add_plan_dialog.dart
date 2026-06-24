import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/tour_plan_model.dart';
import '../add_tour_plan_view.dart';

/// Apple-style dialog wrapper for AddTourPlanView on tablet/web.
/// Shows the shared form in a centered modal with borderRadius: 16.
class AddPlanDialog extends StatelessWidget {
  final TourPlanType planType;
  final AgentModel   agent;
  final VoidCallback onSaved;

  const AddPlanDialog({
    super.key,
    required this.planType,
    required this.agent,
    required this.onSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required TourPlanType planType,
    required AgentModel   agent,
    required VoidCallback onSaved,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.35),
      builder: (_) => AddPlanDialog(
          planType: planType, agent: agent, onSaved: onSaved),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: AppColors.cardBackground.withOpacity(0.97),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 40,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dialog title bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: Row(
                  children: [
                    Text(
                      planType == TourPlanType.collection
                          ? 'New Collection Plan'
                          : 'New Sourcing Plan',
                      style: AppTypography.headline.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: AppColors.systemBackground,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.xmark,
                            size: 14, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              // Shared form view
              AddTourPlanView(
                planType: planType,
                agent:    agent,
                isDialog: true,
                onSaved: () {
                  Navigator.of(context).pop();
                  onSaved();
                },
                onCancel: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
