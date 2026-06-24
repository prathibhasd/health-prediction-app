import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/services/location_service.dart' as loc_service;
import '../../services/policy_cache_service.dart';
import '../../widgets/policy/policy_first_login_sheet.dart';
import 'login_view.dart';

class LoginPage extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  const LoginPage({super.key, required this.onLoginSuccess});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;
  String? errorMessage;
  bool obscurePassword = true;
  LocationData? _currentLocation;
  bool _isLocationEnabled = false;

  Future<void> login() async {
    final username = usernameController.text.trim();
    final password = passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() => errorMessage = 'Please enter username and password');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    // ---- Step 1: Fetch location with permission request ----
    // Only fetch location on mobile/tablet, not on web
    print('📍 [Login] Step 1: Checking platform for location...');
    if (!kIsWeb) {
      print('📍 [Login] Step 1: Fetching location on mobile/tablet...');
      _currentLocation = await loc_service.fetchLocation(forceFresh: true);

      if (_currentLocation != null) {
        _isLocationEnabled = true;
        print('✅ [Login] Location fetched: lat=${_currentLocation!.latitude}, lng=${_currentLocation!.longitude}');
      } else {
        _isLocationEnabled = false;
        print('⚠️  [Login] Location fetch failed or denied');
      }
    } else {
      _isLocationEnabled = false;
      print('⚠️  [Login] Location capture disabled on web platform');
    }

    if (!mounted) return;

    // ---- Step 2: Make login API call ----
    print('📡 [Login] Step 2: Sending login request...');
    final loginData = <String, dynamic>{
      'username': username,
      'password': password,
    };

    // Optional: Include location if fetched successfully
    if (_currentLocation != null) {
      loginData['latitude'] = _currentLocation!.latitude;
      loginData['longitude'] = _currentLocation!.longitude;
      print('📍 Location included in API request');
    }

    final result = await ApiService.post('/auth/login', loginData);

    if (!mounted) return;

    if (result['success'] == true) {
      print('✅ [Login] Login successful');
      final data = result['data'];
      await ApiService.saveToken(data['token']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pg_user', jsonEncode(data['user']));

      // Save location status and coordinates if available
      if (_isLocationEnabled && _currentLocation != null) {
        await prefs.setDouble('login_latitude', _currentLocation!.latitude ?? 0.0);
        await prefs.setDouble('login_longitude', _currentLocation!.longitude ?? 0.0);
        print('📍 Location saved to SharedPreferences');
      }

      // Trigger policy fetch in background
      unawaited(PolicyCacheService().fetchAndCache());

      if (mounted) {
        await PolicyFirstLoginSheet.show(context);
      }

      widget.onLoginSuccess();
    } else {
      setState(() {
        isLoading = false;
        errorMessage = result['error'] ?? 'Login failed. Please try again.';
      });
      print('❌ [Login] Login failed: ${errorMessage}');
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LoginView(
      usernameController: usernameController,
      passwordController: passwordController,
      isLoading: isLoading,
      errorMessage: errorMessage,
      obscurePassword: obscurePassword,
      onTogglePassword: () => setState(() => obscurePassword = !obscurePassword),
      onLogin: login,
    );
  }
}
