import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../views/tour_planner/add_tour_plan_view.dart';

/// Mobile full-screen page for adding a Sourcing tour plan.
/// Receives {agent: AgentModel, date: DateTime?} via GoRouter extra.
class AddSourcingTourPlanPage extends StatelessWidget {
  final AgentModel   agent;
  final DateTime?    initialDate;
  final VoidCallback? onSaved;

  const AddSourcingTourPlanPage({super.key, required this.agent, this.initialDate, this.onSaved});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded,
              color: AppColors.primary, size: 28),
        ),
        title: Text(
          'New Sourcing Plan',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Align(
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
              child: SingleChildScrollView(
                child: AddTourPlanView(
                  planType:    TourPlanType.sourcing,
                  agent:       agent,
                  initialDate: initialDate,
                  onSaved:     () {
                    onSaved?.call();
                    context.pop();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
