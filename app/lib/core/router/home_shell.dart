import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_icon.dart';
import 'routes.dart';

/// The signed-in frame: the current tab and a floating, rounded, frosted
/// navigation bar with 4 tabs (Home first). Switching tab rebuilds the
/// tab's page, so its data is reloaded (a ticket registered on Home is in
/// "Tickets" right away).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const tabs = [
    (path: AppRoutes.home, label: 'Home', icon: AppIcons.home),
    (path: AppRoutes.tickets, label: 'Tickets', icon: AppIcons.ticket),
    (path: AppRoutes.clubs, label: 'Clubs', icon: AppIcons.clubs),
    (path: AppRoutes.profile, label: 'Profile', icon: AppIcons.profile),
  ];

  int get _index {
    final index = tabs.indexWhere((tab) => location.startsWith(tab.path));
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The page goes under the floating bar (lists add bottom padding).
      extendBody: true,
      body: child,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.l,
          0,
          AppSpacing.l,
          AppSpacing.m,
        ),
        child: _FloatingNavBar(
          selected: _index,
          onSelected: (index) => context.go(tabs[index].path),
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.large + 4),
      child: BackdropFilter(
        // Frosted glass: what scrolls behind the bar stays faintly visible.
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(
              alpha: isDark ? 0.78 : 0.86,
            ),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
            borderRadius: BorderRadius.circular(AppRadius.large + 4),
          ),
          child: Row(
            children: [
              for (final (i, tab) in HomeShell.tabs.indexed)
                Expanded(
                  flex: i == selected ? 3 : 2,
                  child: _NavItem(
                    label: tab.label,
                    icon: tab.icon,
                    selected: i == selected,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tab: regular icon at rest; when selected, a gradient pill with the
/// filled icon and its label (animated). Read as a selected button.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = AppMotion.of(context, AppMotion.medium);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.large),
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            height: 48,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? AppSpacing.l : AppSpacing.s,
            ),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.brandGradient : null,
              borderRadius: BorderRadius.circular(AppRadius.large),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.gradientEnd.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.1 : 1,
                  duration: duration,
                  curve: Curves.easeOutBack,
                  child: AppIcon(
                    icon,
                    filled: selected,
                    size: 24,
                    color: selected
                        ? AppColors.onGradient
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: AppSpacing.s),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.onGradient,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
