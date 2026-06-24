import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/device_helper.dart';
import '../../views/dashboard/widgets/futuristic_sidebar.dart';

/// Persistent layout shell for web/tablet.
/// Renders the sidebar on the left and the current routed page on the right.
/// On mobile the shell is transparent — each page handles its own layout.
class WebShellPage extends StatefulWidget {
  final Widget child;
  const WebShellPage({super.key, required this.child});

  @override
  State<WebShellPage> createState() => _WebShellPageState();
}

class _WebShellPageState extends State<WebShellPage> {
  int _roleId = 0;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    if (userStr == null || !mounted) return;
    final user = jsonDecode(userStr) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      _roleId = int.tryParse(
            (user['roleId'] ?? user['role_id'] ?? user['role'] ?? 0)
                .toString()) ??
          0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Mobile: no shell — let each page handle its own full-screen layout.
    if (DeviceHelper.isMobile(context)) return widget.child;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3F7),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Persistent sidebar ───────────────────────────────────
            SizedBox(
              width: 210,
              child: FuturisticSidebar(
                selectedIndex: 0, // active state is URL-driven inside sidebar
                onItemTap: (_) {},
                roleId: _roleId,
              ),
            ),
            const SizedBox(width: 20),
            // ── Content area (current route widget) ──────────────────
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}
