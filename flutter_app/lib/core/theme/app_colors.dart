import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Main backgrounds ────────────────────────────────────────────────────────
  static const Color systemBackground    = Color(0xFFEAF3F7); // soft blue page bg
  static const Color secondaryBackground = Color(0xFFFFFFFF);
  static const Color tertiaryBackground  = Color(0xFFEAF3F7);
  static const Color cardBackground      = Color(0xFFFFFFFF); // pure white cards

  // ── Brand / primary ────────────────────────────────────────────────────────
  static const Color primary      = Color(0xFF2F6F73); // teal blue
  static const Color primaryHover = Color(0xFF275F63); // darker teal on hover

  // ── Sidebar ────────────────────────────────────────────────────────────────
  static const Color sidebarBackground = Color(0xFF1F4E5F); // dark teal sidebar
  static const Color sidebarHover      = Color(0xFF2C6E7F); // hover highlight
  static const Color sidebarActive     = Color(0xFFFFFFFF); // active item bg
  static const Color sidebarActiveText = Color(0xFF1F4E5F); // active item text

  // ── Semantic ───────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF34C759);
  static const Color warning = Color(0xFFFF9500);
  static const Color danger  = Color(0xFFFF3B30);
  static const Color purple  = Color(0xFFAF52DE);
  static const Color teal    = Color(0xFF5AC8FA);
  static const Color indigo  = Color(0xFF5856D6);

  // ── Text ───────────────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF1E2D2F); // headings
  static const Color textSecondary = Color(0xFF5F6F73); // normal text
  static const Color textTertiary  = Color(0xFF9AA9AD); // muted / placeholder

  // ── Separators / borders ───────────────────────────────────────────────────
  static const Color separator       = Color(0xFFE0E6E8);
  static const Color separatorOpaque = Color(0xFFE0E6E8);
  static const Color inputBorder     = Color(0xFFDCE5E8);

  // ── Table ──────────────────────────────────────────────────────────────────
  static const Color tableHeader   = Color(0xFFF4F8FA);
  static const Color tableRowHover = Color(0xFFF0F6F8);

  // ── Gradient card pairs ─────────────────────────────────────────────────────
  static const List<Color> gradientOrangePink = [Color(0xFFFF9F0A), Color(0xFFFF375F)];
  static const List<Color> gradientPurpleBlue = [Color(0xFFBF5AF2), Color(0xFF0A84FF)];
  static const List<Color> gradientGreenTeal  = [Color(0xFF30D158), Color(0xFF5AC8FA)];
  static const List<Color> gradientPinkOrange = [Color(0xFFFF6B6B), Color(0xFFFFB347)];
  static const List<Color> gradientBlueIndigo = [Color(0xFF2F6F73), Color(0xFF1F4E5F)];

  // ── Apple semantic aliases (keep for backward compat) ──────────────────────
  static const Color appleBackground     = Color(0xFFEAF3F7);
  static const Color appleSurface        = Color(0xFFFFFFFF);
  static const Color appleSecondary      = Color(0xFFE0E6E8);
  static const Color appleLabelPrimary   = Color(0xFF1E2D2F);
  static const Color appleLabelSecondary = Color(0x995F6F73);
  static const Color appleLabelTertiary  = Color(0x4D5F6F73);

  // ── Apple named aliases (keep for backward compat) ─────────────────────────
  static const Color appleBlue   = Color(0xFF2F6F73);
  static const Color appleGreen  = Color(0xFF34C759);
  static const Color appleOrange = Color(0xFFFF9500);
  static const Color appleRed    = Color(0xFFFF3B30);
  static const Color applePurple = Color(0xFFAF52DE);
  static const Color appleYellow = Color(0xFFFFCC00);
  static const Color appleGray   = Color(0xFF9AA9AD);
  static const Color appleGray2  = Color(0xFF9AA9AD);
  static const Color appleGray6  = Color(0xFFEAF3F7);
}
