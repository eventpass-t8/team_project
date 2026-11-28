import 'package:eventpass/core/theme/app_colors.dart';
import 'package:eventpass/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio between two colours (1:1 to 21:1).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  group('contrast of text: 4.5:1 or more (WCAG AA)', () {
    final pairs = {
      'white on gradient start': (
        AppColors.onGradient,
        AppColors.gradientStart,
      ),
      'white on gradient end': (AppColors.onGradient, AppColors.gradientEnd),
      'dark: text on background': (
        AppColors.darkText,
        AppColors.darkBackground,
      ),
      'dark: text on surface': (AppColors.darkText, AppColors.darkSurface),
      'dark: secondary on surface': (
        AppColors.darkTextSecondary,
        AppColors.darkSurface,
      ),
      'dark: accent on surface': (AppColors.darkAccent, AppColors.darkSurface),
      'dark: text on accent': (AppColors.onDarkAccent, AppColors.darkAccent),
      'light: text on background': (
        AppColors.lightText,
        AppColors.lightBackground,
      ),
      'light: secondary on background': (
        AppColors.lightTextSecondary,
        AppColors.lightBackground,
      ),
      'light: accent on background': (
        AppColors.lightAccent,
        AppColors.lightBackground,
      ),
      'light: text on accent': (AppColors.onLightAccent, AppColors.lightAccent),
      'QR: black on white': (AppColors.qrForeground, AppColors.qrBackground),
    };
    for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
      test(name, () => expect(contrast(fg, bg), greaterThanOrEqualTo(4.5)));
    }
  });

  test('both themes use the palette and the bundled font', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, AppColors.lightAccent);
    expect(dark.colorScheme.primary, AppColors.darkAccent);
    // Pages are transparent: they are drawn on AppBackground, whose base
    // colour is the theme background.
    expect(light.canvasColor, AppColors.lightBackground);
    expect(dark.canvasColor, AppColors.darkBackground);
    expect(light.scaffoldBackgroundColor, Colors.transparent);
    expect(light.textTheme.bodyMedium?.fontFamily, AppTheme.fontFamily);
  });

  test('buttons are at least 52 px high', () {
    final size = AppTheme.dark().filledButtonTheme.style?.minimumSize?.resolve(
      {},
    );
    expect(size?.height, greaterThanOrEqualTo(52));
  });
}
