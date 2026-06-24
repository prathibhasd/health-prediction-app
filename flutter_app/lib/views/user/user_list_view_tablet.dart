import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/user_model.dart';

class UserListViewTablet extends StatelessWidget {
  final List<UserModel> users;
  final bool            isLoading;
  final String?         error;
  final VoidCallback    onRefresh;
  final VoidCallback    onAddUser;
  final ValueChanged<UserModel> onEdit;

  const UserListViewTablet({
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
            padding: const EdgeInsets.only(right: 16),
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onAddUser,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Add User',
                    style: AppTypography.subheadline.copyWith(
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
                      child: GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:   2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing:  14,
                          childAspectRatio: 2.2,
                        ),
                        itemCount: users.length,
                        itemBuilder: (_, i) => _UserGridCard(
                          user: users[i],
                          onEdit: () => onEdit(users[i]),
                        ),
                      ),
                    ),
    );
  }
}

class _UserGridCard extends StatelessWidget {
  final UserModel    user;
  final VoidCallback onEdit;
  const _UserGridCard({required this.user, required this.onEdit});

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
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary.withOpacity(0.12),
            backgroundImage:
                user.profilePic != null ? NetworkImage(user.profilePic!) : null,
            child: user.profilePic == null
                ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: AppTypography.headline.copyWith(
                        color: AppColors.primary, fontWeight: FontWeight.w700))
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: AppTypography.subheadline
                        .copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1),
                if (user.roleName != null)
                  Text(user.roleName!,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.primary),
                      overflow: TextOverflow.ellipsis),
                if (user.cityName != null)
                  Text(user.cityName!,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary),
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatusDot(isActive: user.isActive),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onEdit,
                child: const Icon(CupertinoIcons.pencil,
                    size: 18, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final bool isActive;
  const _StatusDot({required this.isActive});
  @override
  Widget build(BuildContext context) => Container(
        width: 8, height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive ? AppColors.success : AppColors.textTertiary,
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
          CupertinoButton.filled(onPressed: onAdd, child: const Text('Add User')),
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
              style:
                  AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          CupertinoButton.filled(onPressed: onRetry, child: const Text('Retry')),
        ]),
      );
}
