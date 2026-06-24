import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'glass_card.dart';

/// Top header bar — title, greeting, glass search, notification bell, avatar.
class FuturisticHeader extends StatelessWidget {
  final String userName;
  final String? profilePicUrl;
  final VoidCallback? onMenuTap;   // non-null on mobile → shows hamburger
  final VoidCallback? onNotificationTap;
  final bool showTrailing; // false on web (search+bell shown via Stack overlay)

  const FuturisticHeader({
    super.key,
    required this.userName,
    this.profilePicUrl,
    this.onMenuTap,
    this.onNotificationTap,
    this.showTrailing = true,
  });

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _firstName =>
      userName.trim().isEmpty ? 'there' : userName.trim().split(' ').first;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 520;
        return _buildRow(context, wide);
      },
    );
  }

  Widget _buildRow(BuildContext context, bool wide) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Hamburger (mobile) ───────────────────────────────────────
        if (onMenuTap != null) ...[
          GlassCard(
            padding: const EdgeInsets.all(10),
            borderRadius: 14,
            color: Colors.white,
            onTap: onMenuTap,
            child: const Icon(
              CupertinoIcons.sidebar_left,
              color: Color(0xFF1F4E5F),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
        ],

        // ── Title block ─────────────────────────────────────────────
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Dashboard',
              style: TextStyle(
                color: Color(0xFF1E2D2F),
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                fontFamily: '.SF Pro Display',
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$_greeting, $_firstName 👋',
              style: const TextStyle(
                color: Color(0xFF5F6F73),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),

        if (showTrailing) ...[
          const Spacer(),
        ],

        // ── Avatar ───────────────────────────────────────────────────
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white.withOpacity(0.25), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: profilePicUrl != null && profilePicUrl!.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: profilePicUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => _InitialsWidget(userName),
                  )
                : _InitialsWidget(userName),
          ),
        ),
      ],
    );
  }
}  // end _FuturisticHeaderState / FuturisticHeader

class _InitialsWidget extends StatelessWidget {
  final String name;
  const _InitialsWidget(this.name);

  @override
  Widget build(BuildContext context) => Center(
        child: Text(
          name.trim().isEmpty ? 'U' : name.trim()[0].toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      );
}
