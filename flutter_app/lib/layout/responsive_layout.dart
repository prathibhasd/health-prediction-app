import 'package:flutter/widgets.dart';
import '../core/utils/device_helper.dart';

/// Selects between mobile / tablet / web child based on screen width.
/// Drop this anywhere you need platform-adaptive layout without
/// importing DeviceHelper in every widget.
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? web;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.web,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) return web ?? tablet ?? mobile;
    if (DeviceHelper.isTablet(context)) return tablet ?? mobile;
    return mobile;
  }
}
