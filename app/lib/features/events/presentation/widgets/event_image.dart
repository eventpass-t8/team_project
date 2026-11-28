import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/campus_event.dart';

/// Local pictures used when an event has no poster (docs/credits.md).
abstract final class EventPictures {
  static const assets = [
    'assets/images/events/event_1.jpg',
    'assets/images/events/event_2.jpg',
    'assets/images/events/event_3.jpg',
    'assets/images/events/event_4.jpg',
    'assets/images/events/event_5.jpg',
    'assets/images/events/event_6.jpg',
    'assets/images/events/event_7.jpg',
    'assets/images/events/event_8.jpg',
  ];

  /// Always the SAME picture for the same event: the sum of the character
  /// codes of its id, modulo the number of pictures (`hashCode` is not
  /// stable between runs, so it is not used).
  static String forEventId(String id) {
    final sum = id.codeUnits.fold<int>(0, (total, code) => total + code);
    return assets[sum % assets.length];
  }
}

/// The picture of an event: its poster ([CampusEvent.posterUrl]) if any,
/// otherwise a local picture; a pink-purple gradient if the file cannot be
/// loaded. Decoded at the size it is shown (memory).
class EventImage extends StatelessWidget {
  const EventImage({super.key, required this.event, this.semanticLabel});

  final CampusEvent event;

  /// `null`: decorative (the title is written next to it).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = MediaQuery.devicePixelRatioOf(context);
        final width = constraints.maxWidth.isFinite
            ? (constraints.maxWidth * ratio).round()
            : null;
        Widget fallback(BuildContext _, Object _, StackTrace? _) =>
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppColors.brandGradient),
            );
        final poster = event.posterUrl;
        final image = poster != null
            ? Image.network(
                poster,
                fit: BoxFit.cover,
                cacheWidth: width,
                errorBuilder: fallback,
              )
            : Image.asset(
                EventPictures.forEventId(event.id),
                fit: BoxFit.cover,
                cacheWidth: width,
                errorBuilder: fallback,
              );
        return Semantics(
          image: semanticLabel != null,
          label: semanticLabel,
          excludeSemantics: true,
          child: SizedBox.expand(child: image),
        );
      },
    );
  }
}
