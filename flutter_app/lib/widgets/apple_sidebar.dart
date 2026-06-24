import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/network/api_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Apple-style floating sidebar for web/tablet layouts.
/// Width: 260px. Floating card with soft shadow, rounded sections,
/// icon + label nav items with smooth hover animation.
class AppleSidebar extends StatefulWidget {
  final String userName;
  final String? profilePicUrl;
  final List<SidebarItem> items;
  final String currentPath;

  const AppleSidebar({
    super.key,
    required this.userName,
    required this.profilePicUrl,
    required this.items,
    required this.currentPath,
  });

  static const double width = 260;

  @override
  State<AppleSidebar> createState() => _AppleSidebarState();
}

class _AppleSidebarState extends State<AppleSidebar> {
  /// Labels of currently expanded group items.
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    // Auto-expand any group whose child path is active.
    for (final item in widget.items) {
      if (item.isGroup &&
          item.children.any(
              (c) => widget.currentPath.startsWith(c.pathPrefix))) {
        _expanded.add(item.label);
      }
    }
  }

  void _toggleGroup(String label) =>
      setState(() => _expanded.contains(label)
          ? _expanded.remove(label)
          : _expanded.add(label));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppleSidebar.width,
      color: AppColors.systemBackground,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        children: [
          // Floating sidebar card
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 30,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  children: [
                    _buildHeader(context),
                    const Divider(
                        height: 1,
                        thickness: 0.5,
                        color: AppColors.separator),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 12),
                        children: [
                          for (final item in widget.items) ...[
                            // Optional section label above this item
                            if (item.sectionLabel != null)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 14, 12, 4),
                                child: Text(
                                  item.sectionLabel!.toUpperCase(),
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textTertiary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            // Group (expandable) vs leaf item
                            if (item.isGroup)
                              _SidebarGroupItem(
                                item: item,
                                isExpanded: _expanded.contains(item.label),
                                currentPath: widget.currentPath,
                                onToggle: () => _toggleGroup(item.label),
                              )
                            else
                              _SidebarNavItem(
                                item: item,
                                isActive: widget.currentPath
                                    .startsWith(item.pathPrefix),
                              ),
                          ],
                        ],
                      ),
                    ),
                    _buildFooter(context),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo row
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.gradientBlueIndigo,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(CupertinoIcons.drop_fill,
                    color: Colors.white, size: 17),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PlasmaGen',
                    style: AppTypography.headline.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  Text('2026',
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textTertiary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Profile row
          GestureDetector(
            onTap: () => context.goNamed('profile'),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.systemBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _buildAvatar(widget.profilePicUrl, widget.userName, radius: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.userName,
                          style: AppTypography.subheadline.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text('View profile',
                            style: AppTypography.caption
                                .copyWith(color: AppColors.primary)),
                      ],
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right,
                      size: 12, color: AppColors.textTertiary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: _SignOutButton(),  // StatefulWidget with const constructor
    );
  }



  static Widget _buildAvatar(String? url, String name,
      {double radius = 18}) {
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
          radius: radius,
          backgroundImage: CachedNetworkImageProvider(url));
    }
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      child: Text(
        initial,
        style: TextStyle(
            color: Colors.white,
            fontSize: radius * 0.85,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Data model for a sidebar navigation item.
class SidebarItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Empty string → group parent (non-navigable).
  final String routeName;

  /// Empty string → never highlighted as active.
  final String pathPrefix;

  /// When non-null, renders a small section label above this item.
  final String? sectionLabel;

  /// When non-empty, this item renders as an expandable group.
  final List<SidebarItem> children;

  const SidebarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.routeName  = '',
    this.pathPrefix = '',
    this.sectionLabel,
    this.children = const [],
  });

  bool get isGroup => children.isNotEmpty;
}

// ── Expandable group item ─────────────────────────────────────────────────────

class _SidebarGroupItem extends StatefulWidget {
  final SidebarItem item;
  final bool isExpanded;
  final String currentPath;
  final VoidCallback onToggle;

  const _SidebarGroupItem({
    required this.item,
    required this.isExpanded,
    required this.currentPath,
    required this.onToggle,
  });

  @override
  State<_SidebarGroupItem> createState() => _SidebarGroupItemState();
}

class _SidebarGroupItemState extends State<_SidebarGroupItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final anyChildActive = widget.item.children
        .any((c) => widget.currentPath.startsWith(c.pathPrefix));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Parent row (toggle) ───────────────────────────────────────────
        MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit:  (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(vertical: 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: anyChildActive
                    ? AppColors.primary.withOpacity(0.08)
                    : _hovered
                        ? AppColors.systemBackground
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    anyChildActive
                        ? widget.item.activeIcon
                        : widget.item.icon,
                    size: 18,
                    color: anyChildActive
                        ? AppColors.primary
                        : _hovered
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      style: AppTypography.subheadline.copyWith(
                        fontSize: 14,
                        color: anyChildActive
                            ? AppColors.primary
                            : _hovered
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                        fontWeight: anyChildActive || widget.isExpanded
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: widget.isExpanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 12,
                      color: anyChildActive
                          ? AppColors.primary
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Children (animated) ───────────────────────────────────────────
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 200),
          crossFadeState: widget.isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Column(
              children: widget.item.children
                  .map((child) => _SidebarNavItem(
                        item: child,
                        isActive:
                            widget.currentPath.startsWith(child.pathPrefix),
                      ))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final SidebarItem item;
  final bool isActive;

  const _SidebarNavItem({required this.item, required this.isActive});

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isActive;

    return Semantics(
      label: widget.item.label,
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: () => context.goNamed(widget.item.routeName),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: active
                  ? AppColors.primary.withOpacity(0.10)
                  : _hovered
                      ? AppColors.systemBackground
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  active ? widget.item.activeIcon : widget.item.icon,
                  size: 18,
                  color: active
                      ? AppColors.primary
                      : _hovered
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.item.label,
                    style: AppTypography.subheadline.copyWith(
                      fontSize: 14,
                      color: active
                          ? AppColors.primary
                          : _hovered
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                      fontWeight: active
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (active)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sign-out button ───────────────────────────────────────────────────────────

class _SignOutButton extends StatefulWidget {
  const _SignOutButton();

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  bool _hovered = false;

  Future<void> _confirmSignOut() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ApiService.clearToken();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: _confirmSignOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.danger.withOpacity(0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.square_arrow_left,
                size: 18,
                color: _hovered ? AppColors.danger : AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                'Sign Out',
                style: AppTypography.subheadline.copyWith(
                  fontSize: 14,
                  color: _hovered ? AppColors.danger : AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
