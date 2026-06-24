import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'layout_breakpoints.dart';

class DeviceHelper {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < LayoutBreakpoints.tablet;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= LayoutBreakpoints.tablet && w < LayoutBreakpoints.desktop;
  }

  static bool isWeb(BuildContext context) =>
      MediaQuery.of(context).size.width >= LayoutBreakpoints.desktop;

  static bool get isWebPlatform => kIsWeb;
}
