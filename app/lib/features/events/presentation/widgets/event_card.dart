import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/campus_event.dart';
import 'event_image.dart';

/// One event in the list: its picture (date and places on it), then title,
/// time and place. Grows under the mouse, sinks when pressed, and its
/// picture flies to the details page (Hero).
class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.onTap});

  final CampusEvent event;
  final VoidCallback? onTap;

  /// Shared with the details page header (same tag = the picture flies).
  static String heroTag(String eventId) => 'event-picture-$eventId';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: Pressable(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: heroTag(event.id),
                    child: EventImage(event: event),
                  ),
                  Positioned(
                    left: AppSpacing.m,
                    top: AppSpacing.m,
                    child: _GlassLabel(
                      text: MaterialLocalizations.of(
                        context,
                      ).formatShortMonthDay(event.startsAt),
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.m,
                    top: AppSpacing.m,
                    child: _PlacesChip(event: event),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  _InfoLine(
                    icon: AppIcons.clock,
                    text: formatEventDate(context, event.startsAt),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _InfoLine(icon: AppIcons.mapPin, text: event.location),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small frosted label on a picture (always dark text on light glass, so
/// it stays readable whatever the photo).
class _GlassLabel extends StatelessWidget {
  const _GlassLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.lightText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// "Mon, Dec 1, 2026 · 6:30 PM" in the language and format of the device.
String formatEventDate(BuildContext context, DateTime date) {
  final localizations = MaterialLocalizations.of(context);
  final day = localizations.formatMediumDate(date);
  final time = localizations.formatTimeOfDay(
    TimeOfDay.fromDateTime(date),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$day · $time';
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final AppIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        AppIcon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Places left, with colour AND text (colour alone is not accessible).
class _PlacesChip extends StatelessWidget {
  const _PlacesChip({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (event) {
      CampusEvent(isCancelled: true) => (
        'Cancelled',
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      CampusEvent(isUnlimited: true) => (
        'Open',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      CampusEvent(isFull: true) => (
        'Full · waiting list',
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      CampusEvent(:final seatsLeft) => (
        seatsLeft == 1 ? '1 place left' : '$seatsLeft places left',
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
