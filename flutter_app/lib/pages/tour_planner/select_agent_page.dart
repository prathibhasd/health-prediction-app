import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';

/// RBE selects a field agent before creating a tour plan.
/// Pushes [AgentModel] back as pop result, OR navigates directly to add page.
class SelectAgentPage extends StatefulWidget {
  /// 'collection' or 'sourcing' — passed through to the add-plan page.
  final String planType;
  const SelectAgentPage({super.key, required this.planType});

  @override
  State<SelectAgentPage> createState() => _SelectAgentPageState();
}

class _SelectAgentPageState extends State<SelectAgentPage> {
  List<AgentModel> _agents = [];
  List<AgentModel> _filtered = [];
  bool _isLoading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadAgents();
  }

  Future<void> _loadAgents() async {
    final res = await ApiService.get('/tour-plans/agents');
    if (!mounted) return;
    if (res['success'] == true) {
      final list = (res['data'] as List? ?? []).map((j) => AgentModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _agents = list;
        _filtered = list;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _onSearch(String q) {
    setState(() {
      _search = q;
      _filtered = _agents.where((a) {
        final s = q.toLowerCase();
        return a.fullName.toLowerCase().contains(s) ||
            (a.city?.toLowerCase().contains(s) ?? false) ||
            a.roleName.toLowerCase().contains(s) ||
            (a.employeeId?.toLowerCase().contains(s) ?? false);
      }).toList();
    });
  }

  void _selectAgent(AgentModel agent) {
    // If agent is a "both agent" (role 11), show dialog to select plan type
    if (agent.roleId == 11) {
      _showPlanTypeDialog(agent);
      return;
    }

    // For other agents, use the default plan type
    context.pushNamed(
      widget.planType == 'sourcing' ? 'addSourcingTourPlan' : 'addTourPlan',
      extra: agent,
    );
  }

  void _showPlanTypeDialog(AgentModel agent) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text(
          'Select Plan Type',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        content: Text(
          'This agent can handle both collection and sourcing. Which type would you like to create?',
          style: AppTypography.footnote.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.pushNamed('addTourPlan', extra: agent);
            },
            child: const Text(
              'Collection',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.pushNamed('addSourcingTourPlan', extra: agent);
            },
            child: const Text(
              'Sourcing',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
          child: const Icon(Icons.chevron_left_rounded, color: AppColors.primary, size: 28),
        ),
        title: Text(
          'Select Agent',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: CupertinoSearchTextField(
              placeholder: 'Search agents...',
              onChanged: _onSearch,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          // ── Agent list ──
          Expanded(
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator(radius: 14))
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          _search.isEmpty ? 'No agents found.' : 'No results for "$_search"',
                          style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _AgentCard(
                          agent: _filtered[i],
                          onTap: () => _selectAgent(_filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _AgentCard extends StatelessWidget {
  final AgentModel agent;
  final VoidCallback onTap;

  const _AgentCard({required this.agent, required this.onTap});

  Color get _roleColor {
    switch (agent.roleId) {
      case 8:
        return AppColors.primary;
      case 9:
        return const Color(0xFF27AE60);
      case 11:
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _roleColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  agent.fullName.isNotEmpty ? agent.fullName[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _roleColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Name + role + city
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    agent.fullName,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _roleColor.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          agent.roleName,
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _roleColor,
                          ),
                        ),
                      ),
                      if (agent.city != null && agent.city!.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        const Icon(CupertinoIcons.location, size: 11, color: AppColors.textTertiary),
                        const SizedBox(width: 2),
                        Text(
                          agent.city!,
                          style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Employee ID + chevron
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (agent.employeeId != null)
                  Text(
                    agent.employeeId!,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                const SizedBox(height: 4),
                const Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.textTertiary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
