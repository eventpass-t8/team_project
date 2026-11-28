import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The YorPass backdrop: the theme background with two soft pink and purple
/// glows ("aurora"). Static (no endless animation: battery, and tests can
/// settle). Every page is drawn on it; page Scaffolds are transparent.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final strength = isDark ? 0.34 : 0.16;
    return ColoredBox(
      color: base,
      child: Stack(
        children: [
          _Glow(
            color: AppColors.gradientStart.withValues(alpha: strength),
            alignment: const Alignment(-1.3, -1.1),
          ),
          _Glow(
            color: AppColors.gradientEnd.withValues(alpha: strength),
            alignment: const Alignment(1.4, 0.9),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.alignment});

  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: alignment,
              radius: 1.1,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
