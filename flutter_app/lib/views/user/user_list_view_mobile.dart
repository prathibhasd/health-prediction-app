import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/user_model.dart';

class UserListViewMobile extends StatelessWidget {
  final List<UserModel> users;
  final bool            isLoading;
  final String?         error;
  final VoidCallback    onRefresh;
  final VoidCallback    onAddUser;
  final ValueChanged<UserModel> onEdit;

  const UserListViewMobile({
    super.key,
    required this.users,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
    required this.onAddUser,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Users',
            style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onAddUser,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Add User',
                    style: AppTypography.footnote.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : error != null
              ? _ErrorState(message: error!, onRetry: onRefresh)
              : users.isEmpty
                  ? _EmptyState(onAdd: onAddUser)
                  : RefreshIndicator(
                      onRefresh: () async => onRefresh(),
                      color: AppColors.primary,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _UserCard(
                          user: users[i],
                          onEdit: () => onEdit(users[i]),
                        ),
                      ),
                    ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserModel    user;
  final VoidCallback onEdit;
  const _UserCard({required this.user, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withOpacity(0.12),
            backgroundImage: user.profilePic != null
                ? NetworkImage(user.profilePic!)
                : null,
            child: user.profilePic == null
                ? Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: AppTypography.headline.copyWith(
                        color: AppColors.primary, fontWeight: FontWeight.w700),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: AppTypography.subheadline
                        .copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                if (user.roleName != null)
                  Text(user.roleName!,
                      style: AppTypography.footnote
                          .copyWith(color: AppColors.primary)),
                if (user.entityName != null)
                  Text(user.entityName!,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary),
                      overflow: TextOverflow.ellipsis),
                if (user.mobile != null)
                  Text(user.mobile!,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _StatusBadge(isActive: user.isActive),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Edit',
                      style: AppTypography.caption.copyWith(
                          color: AppColors.primary, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            color: isActive ? AppColors.success : AppColors.textTertiary,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.person_2,
              size: 56, color: AppColors.textTertiary.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text('No users yet',
              style: AppTypography.title3
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Tap Add User to create the first user.',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textTertiary),
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          CupertinoButton.filled(
            onPressed: onAdd,
            child: const Text('Add User'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 48, color: AppColors.danger),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            CupertinoButton.filled(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
