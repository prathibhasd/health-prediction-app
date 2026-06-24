import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/user_model.dart';

class UserListViewWeb extends StatelessWidget {
  final List<UserModel> users;
  final bool            isLoading;
  final String?         error;
  final VoidCallback    onRefresh;
  final VoidCallback    onAddUser;
  final ValueChanged<UserModel> onEdit;

  const UserListViewWeb({
    super.key,
    required this.users,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
    required this.onAddUser,
    required this.onEdit,
  });

  static const _cols = [
    'Name', 'Entity', 'Role', 'Gender',
    'Mobile No', 'Email', 'City', 'Status', 'Actions',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────────
            Row(
              children: [
                Text('Users',
                    style: AppTypography.title2
                        .copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                FilledButton.icon(
                  onPressed: onAddUser,
                  icon: const Icon(CupertinoIcons.person_add, size: 16),
                  label: const Text('Add User'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Table ──────────────────────────────────────────────────────
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: isLoading
                    ? const Center(child: CupertinoActivityIndicator())
                    : error != null
                        ? _ErrorState(message: error!, onRetry: onRefresh)
                        : users.isEmpty
                            ? _EmptyState(onAdd: onAddUser)
                            : Column(
                                children: [
                                  _TableHeader(cols: _cols),
                                  Expanded(
                                    child: ListView.builder(
                                      itemCount: users.length,
                                      itemBuilder: (_, i) => _TableRow(
                                        user:     users[i],
                                        isEven:   i.isEven,
                                        onEdit:   () => onEdit(users[i]),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Table header ───────────────────────────────────────────────────────────────
class _TableHeader extends StatelessWidget {
  final List<String> cols;
  const _TableHeader({required this.cols});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(
          bottom: BorderSide(
              color: AppColors.textTertiary.withOpacity(0.15), width: 1),
        ),
      ),
      child: Row(
        children: cols
            .map((c) => Expanded(
                  child: Text(c,
                      style: AppTypography.caption.copyWith(
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5)),
                ))
            .toList(),
      ),
    );
  }
}

// ── Table row ──────────────────────────────────────────────────────────────────
class _TableRow extends StatefulWidget {
  final UserModel    user;
  final bool         isEven;
  final VoidCallback onEdit;
  const _TableRow(
      {required this.user, required this.isEven, required this.onEdit});

  @override
  State<_TableRow> createState() => _TableRowState();
}

class _TableRowState extends State<_TableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: _hovered
              ? AppColors.primary.withOpacity(0.04)
              : widget.isEven
                  ? Colors.transparent
                  : AppColors.systemBackground.withOpacity(0.5),
          border: Border(
            bottom: BorderSide(
                color: AppColors.textTertiary.withOpacity(0.08), width: 1),
          ),
        ),
        child: Row(
          children: [
            // Name + avatar
            Expanded(
              child: Row(children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primary.withOpacity(0.12),
                  backgroundImage: widget.user.profilePic != null
                      ? NetworkImage(widget.user.profilePic!)
                      : null,
                  child: widget.user.profilePic == null
                      ? Text(
                          widget.user.name.isNotEmpty
                              ? widget.user.name[0].toUpperCase()
                              : '?',
                          style: AppTypography.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700))
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(widget.user.name,
                      style: AppTypography.subheadline
                          .copyWith(fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis),
                ),
              ]),
            ),
            _Cell(widget.user.entityName ?? '—'),
            _Cell(widget.user.roleName ?? '—'),
            _Cell(widget.user.gender ?? '—'),
            _Cell(widget.user.mobile ?? '—'),
            _Cell(widget.user.email ?? '—'),
            _Cell(widget.user.cityName ?? '—'),
            // Status
            Expanded(
              child: _StatusBadge(isActive: widget.user.isActive),
            ),
            // Actions
            Expanded(
              child: GestureDetector(
                onTap: widget.onEdit,
                child: Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(CupertinoIcons.pencil,
                        size: 13, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('Edit',
                        style: AppTypography.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  const _Cell(this.text);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Text(text,
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textSecondary),
            overflow: TextOverflow.ellipsis),
      );
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.success.withOpacity(0.12)
              : AppColors.textTertiary.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          isActive ? 'Active' : 'Inactive',
          style: AppTypography.caption.copyWith(
              color:      isActive ? AppColors.success : AppColors.textTertiary,
              fontWeight: FontWeight.w600),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(CupertinoIcons.person_2,
              size: 56, color: AppColors.textTertiary.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text('No users yet',
              style: AppTypography.title3
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onAdd,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Add User'),
          ),
        ]),
      );
}

class _ErrorState extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(CupertinoIcons.exclamationmark_circle,
              size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          CupertinoButton.filled(
              onPressed: onRetry, child: const Text('Retry')),
        ]),
      );
}
