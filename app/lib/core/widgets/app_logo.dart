import 'package:flutter/material.dart';

import '../brand/app_brand.dart';
import '../theme/app_spacing.dart';

/// The YorPass logo (Christelle's file, not redrawn) with the name next to
/// it or below it. If the image is missing, the name alone is shown.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 64,
    this.direction = Axis.vertical,
    this.showName = true,
    this.asset = AppBrand.logoAsset,
  });

  /// Side of the square image, in logical pixels.
  final double size;
  final Axis direction;
  final bool showName;

  /// [AppBrand.logoAsset] by default; [AppBrand.logoOnDarkAsset] on dark.
  final String asset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Text(
      AppBrand.name,
      style:
          (direction == Axis.vertical
                  ? theme.textTheme.headlineSmall
                  : theme.textTheme.titleLarge)
              ?.copyWith(fontWeight: FontWeight.w700),
    );
    return Semantics(
      label: AppBrand.name,
      container: true,
      excludeSemantics: true,
      child: Flex(
        direction: direction,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            asset,
            width: size,
            height: size,
            cacheWidth: (size * 3).round(),
            // No image file: the name below is enough (never a broken icon).
            errorBuilder: (_, _, _) =>
                showName ? const SizedBox.shrink() : name,
          ),
          if (showName) ...[
            SizedBox(
              width: direction == Axis.horizontal ? AppSpacing.s : 0,
              height: direction == Axis.vertical ? AppSpacing.s : 0,
            ),
            name,
          ],
        ],
      ),
    );
  }
}
