import 'package:flutter/material.dart';

import '../../domain/entities/campus_event.dart';
import '../../../../core/widgets/app_icon.dart';

/// The optional parts of an event (poster, category, dress code, guests).
/// The API does not send them yet (proposed to Member 2): every part that is
/// missing is simply not drawn, so nothing invented ever appears.
class EventPoster extends StatelessWidget {
  const EventPoster({super.key, required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final url = event.posterUrl;
    if (url == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            semanticLabel: 'Poster of ${event.title}',
            // A broken or unreachable image takes no room at all.
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Category chip, dress code and guests: each one hidden when absent.
class EventExtraInfo extends StatelessWidget {
  const EventExtraInfo({super.key, required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <Widget>[
      if (event.dressCode case final dressCode?)
        _Row(icon: AppIcons.tShirt, label: 'Dress code', value: dressCode),
      if (event.guests.isNotEmpty)
        _Row(
          icon: AppIcons.microphone,
          label: event.guests.length == 1 ? 'Guest' : 'Guests',
          value: event.guests.join(', '),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows)
          DefaultTextStyle.merge(style: theme.textTheme.bodyLarge, child: row),
      ],
    );
  }
}

/// The category as a chip with words (never a colour alone).
class EventCategoryChip extends StatelessWidget {
  const EventCategoryChip({super.key, required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final category = event.category;
    if (category == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: Chip(
        avatar: const AppIcon(AppIcons.tag, size: 18),
        label: Text(category),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final AppIconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
