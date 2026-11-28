import 'package:flutter/widgets.dart';

/// Spacing, corner radii, sizes and motion: one place, so every screen has
/// the same rhythm.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const small = 16.0;
  static const medium = 20.0;
  static const large = 24.0;
}

abstract final class AppSizes {
  /// Main buttons: easy to hit (accessibility).
  static const minButtonHeight = 52.0;
}

/// Short animations (150 to 300 ms) that respect the phone setting
/// "remove animations": then every duration becomes zero.
abstract final class AppMotion {
  static const short = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 220);
  static const long = Duration(milliseconds: 300);

  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : duration;
}
