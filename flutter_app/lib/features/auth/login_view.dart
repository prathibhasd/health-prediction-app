import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/network/api_service.dart';

class LoginView extends StatefulWidget {
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool isLoading;
  final String? errorMessage;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;

  const LoginView({
    super.key,
    required this.usernameController,
    required this.passwordController,
    required this.isLoading,
    required this.errorMessage,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onLogin,
  });

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> with TickerProviderStateMixin {
  late final AnimationController _shakeCtrl;
  late final Animation<double> _shakeAnim;
  late final AnimationController _enterCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn),
    );

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _fadeAnim = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic));

    _enterCtrl.forward();
  }

  @override
  void didUpdateWidget(LoginView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorMessage != null && oldWidget.errorMessage != widget.errorMessage) {
      _shakeCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  Future<void> _showDebugSettings() async {
    final currentUrl = await ApiService.getCustomBaseUrl() ?? '';
    final controller = TextEditingController(text: currentUrl);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => _DebugSettingsDialog(
        currentUrl: currentUrl,
        controller: controller,
        parentContext: context,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Tooltip(
          message: 'Debug: Configure API URL',
          child: FloatingActionButton(
            mini: true,
            backgroundColor: Colors.grey[600],
            onPressed: _showDebugSettings,
            child: const Icon(Icons.settings, size: 20),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF4FF), Color(0xFFD6E9FF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SizedBox.expand(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: _shake(_LoginCard(
                          usernameController: widget.usernameController,
                          passwordController: widget.passwordController,
                          isLoading: widget.isLoading,
                          errorMessage: widget.errorMessage,
                          obscurePassword: widget.obscurePassword,
                          onTogglePassword: widget.onTogglePassword,
                          onLogin: widget.onLogin,
                        )),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '© Copyright PlasmaGen. All Rights Reserved.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF7A8FA6),
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Designed & Developed by PharmIT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF7A8FA6),
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shake(Widget child) {
    return AnimatedBuilder(
      animation: _shakeAnim,
      child: child,
      builder: (context, child) {
        final t = _shakeAnim.value;
        final dx = t == 0 ? 0.0 : 9.0 * (0.5 - (t % 0.25) / 0.25).abs();
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

// ── _LoginCard ────────────────────────────────────────────────────────────────
class _LoginCard extends StatelessWidget {
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool isLoading;
  final String? errorMessage;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;

  const _LoginCard({
    required this.usernameController,
    required this.passwordController,
    required this.isLoading,
    required this.errorMessage,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF6FB1FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A90E2).withOpacity(0.35),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Logo ──────────────────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4A90E2), Color(0xFF357ABD)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4A90E2).withOpacity(0.40),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.drop_fill,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'PlasmaGen',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    fontFamily: '.SF Pro Display',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '2 0 2 6',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 4.0,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Container(height: 0.5, color: Colors.white.withOpacity(0.30)),
          const SizedBox(height: 20),

          // ── Welcome text ──────────────────────────────────────────────────
          const Text(
            'Welcome back',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              fontFamily: '.SF Pro Display',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sign in to your account',
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 20),

          // ── Username field ────────────────────────────────────────────────
          _BlueField(
            controller: usernameController,
            placeholder: 'Username',
            prefixIcon: CupertinoIcons.person,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),

          // ── Password field ────────────────────────────────────────────────
          _BlueField(
            controller: passwordController,
            placeholder: 'Password',
            prefixIcon: CupertinoIcons.lock,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onLogin(),
            suffixIcon: GestureDetector(
              onTap: onTogglePassword,
              child: Icon(
                obscurePassword ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                color: const Color(0xFF9AA4B2),
                size: 18,
              ),
            ),
          ),

          // ── Error banner ──────────────────────────────────────────────────
          if (errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.exclamationmark_circle,
                    color: Color(0xFFEF4444),
                    size: 15,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // ── Sign In button ────────────────────────────────────────────────
          _BlueButton(
            isLoading: isLoading,
            onTap: isLoading ? null : onLogin,
          ),
        ],
      ),
    );
  }
}

// ── _BlueField ────────────────────────────────────────────────────────────────
class _BlueField extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;
  final IconData prefixIcon;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  const _BlueField({
    required this.controller,
    required this.placeholder,
    required this.prefixIcon,
    this.obscureText = false,
    this.textInputAction,
    this.keyboardType,
    this.onSubmitted,
    this.suffixIcon,
  });

  @override
  State<_BlueField> createState() => _BlueFieldState();
}

class _BlueFieldState extends State<_BlueField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (v) => setState(() => _focused = v),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _focused ? const Color(0xFF4A90E2) : const Color(0xFFD6E9FF),
            width: _focused ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Icon(widget.prefixIcon, color: const Color(0xFF7AAED6), size: 17),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: widget.controller,
                obscureText: widget.obscureText,
                textInputAction: widget.textInputAction,
                keyboardType: widget.keyboardType,
                onSubmitted: widget.onSubmitted,
                style: const TextStyle(
                  color: Color(0xFF1A3C6E),
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  hintText: widget.placeholder,
                  hintStyle: const TextStyle(
                    color: Color(0xFF9AA4B2),
                    fontSize: 15,
                  ),
                  filled: true,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                cursorColor: const Color(0xFF4A90E2),
              ),
            ),
            if (widget.suffixIcon != null) ...[
              widget.suffixIcon!,
              const SizedBox(width: 14),
            ],
          ],
        ),
      ),
    );
  }
}

// ── _BlueButton ───────────────────────────────────────────────────────────────
class _BlueButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onTap;

  const _BlueButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 46,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: onTap == null
                ? [
                    const Color(0xFF6FB1FC).withOpacity(0.6),
                    const Color(0xFF4A90E2).withOpacity(0.6),
                  ]
                : const [Color(0xFF7EC8FF), Color(0xFF4A90E2)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: onTap == null
              ? []
              : [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'Sign In',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
        ),
      ),
    );
  }
}

// ── _DebugSettingsDialog ───────────────────────────────────────────────────────
class _DebugSettingsDialog extends StatefulWidget {
  final String currentUrl;
  final TextEditingController controller;
  final BuildContext parentContext;

  const _DebugSettingsDialog({
    required this.currentUrl,
    required this.controller,
    required this.parentContext,
  });

  @override
  State<_DebugSettingsDialog> createState() => _DebugSettingsDialogState();
}

class _DebugSettingsDialogState extends State<_DebugSettingsDialog> {
  bool _isTesting = false;
  String? _testResult;

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });
    try {
      final testUrl = widget.controller.text.trim();
      final urlToTest = testUrl.isEmpty ? (await ApiService.getEffectiveBaseUrl()) : testUrl;
      final response = await http.get(Uri.parse('$urlToTest/status')).timeout(const Duration(seconds: 5));
      setState(() {
        _testResult = response.statusCode == 200 ? '✓ API is reachable' : '✗ API responded with ${response.statusCode}';
        _isTesting = false;
      });
    } catch (e) {
      setState(() {
        _testResult = '✗ Cannot reach API: ${e.toString().split('\n').first}';
        _isTesting = false;
      });
    }
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Debug: API Configuration'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Custom API Base URL (leave empty for default)',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: widget.controller,
            decoration: InputDecoration(
              hintText: 'e.g., http://192.168.1.X:3000/api',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.all(12),
            ),
            minLines: 1,
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Default: 192.168.43.67:3000\nCurrent: ${widget.currentUrl.isEmpty ? "Default" : widget.currentUrl}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
          if (_testResult != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _testResult!.contains('✓') ? Colors.green : Colors.red,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _testResult!,
                style: TextStyle(
                  fontSize: 12,
                  color: _testResult!.contains('✓') ? Colors.green : Colors.red,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (_isTesting)
          const SizedBox(
            width: 20,
            height: 20,
            child: Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else ...[
          TextButton(
            onPressed: _testConnection,
            child: const Text('Test Connection', style: TextStyle(color: Colors.blue)),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            await ApiService.setCustomBaseUrl('');
            if (mounted) Navigator.pop(context);
            ScaffoldMessenger.of(widget.parentContext).showSnackBar(
              const SnackBar(content: Text('Reset to default API URL. Please restart app.')),
            );
          },
          child: const Text('Reset', style: TextStyle(color: Colors.orange)),
        ),
        TextButton(
          onPressed: () async {
            final url = widget.controller.text.trim();
            await ApiService.setCustomBaseUrl(url);
            if (mounted) Navigator.pop(context);
            ScaffoldMessenger.of(widget.parentContext).showSnackBar(
              SnackBar(
                content: Text(url.isEmpty ? 'Reset to default. Restart app.' : 'Saved: $url. Restart app.'),
              ),
            );
          },
          child: const Text('Save', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
