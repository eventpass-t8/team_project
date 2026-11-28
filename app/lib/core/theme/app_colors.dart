import 'package:flutter/material.dart';

/// THE palette of YorPass: the ONLY file with brand colours. Screens never
/// write a colour themselves; they read the theme (or these constants).
///
/// PROVISIONAL values (Christelle will send the final palette). Every text
/// pair below was checked at 4.5:1 or more (WCAG AA), see
/// test/core/theme/app_theme_test.dart.
abstract final class AppColors {
  // ---- Brand gradient (main buttons, highlights) -------------------------
  static const gradientStart = Color(0xFFD6195C); // PROVISIONAL
  static const gradientEnd = Color(0xFFB016B0); // PROVISIONAL

  /// Text and icons on the gradient (5.06:1 and 5.85:1).
  static const onGradient = Color(0xFFFFFFFF);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  // ---- Dark theme ---------------------------------------------------------
  static const darkBackground = Color(0xFF0E0E10); // PROVISIONAL
  static const darkSurface = Color(0xFF1C1C20); // PROVISIONAL
  static const darkText = Color(0xFFF5F5F7); // PROVISIONAL
  static const darkTextSecondary = Color(0xFFB3B3BC); // PROVISIONAL
  static const darkAccent = Color(0xFFFF5C9A); // PROVISIONAL

  /// Text on [darkAccent]: dark, because white on it is only 2.9:1.
  static const onDarkAccent = Color(0xFF0E0E10);

  // ---- Light theme --------------------------------------------------------
  static const lightBackground = Color(0xFFFFF7FA); // PROVISIONAL
  static const lightSurface = Color(0xFFFFFFFF); // PROVISIONAL
  static const lightText = Color(0xFF17131A); // PROVISIONAL
  static const lightTextSecondary = Color(0xFF5F5866); // PROVISIONAL
  static const lightAccent = Color(0xFFC2185B); // PROVISIONAL
  static const onLightAccent = Color(0xFFFFFFFF);

  // ---- Fixed, never themed ------------------------------------------------
  /// The ticket QR code stays black on white in BOTH themes (scanners).
  static const qrForeground = Color(0xFF000000);
  static const qrBackground = Color(0xFFFFFFFF);

  /// Dark veil over photos, so white text on them stays readable.
  static const photoScrim = Color(0xD90E0E10);
}
