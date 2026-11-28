import 'dart:math';

import '../../events/domain/entities/campus_event.dart';

/// Every splash sentence, in ONE place (French if the phone is in French,
/// English otherwise; the rest of the app stays in English until phase G).
/// `{event}` is replaced by the name of the next event.
abstract final class SplashTexts {
  static const genericFr = [
    'On prépare la fête…',
    'Ton agenda va te remercier.',
    'Quoi de prévu sur le campus ?',
  ];
  static const genericEn = [
    'Warming up the party…',
    'Your calendar will thank you.',
    "What's on at campus?",
  ];
  static const weekendFr = ["C'est le week-end, tu vas où ?"];
  static const weekendEn = ["It's the weekend. Where to?"];
  static const eventFr = [
    '{event} arrive. Tu as pris ton ticket ?',
    'On se voit à {event} ?',
  ];
  static const eventEn = [
    '{event} is coming. Got your ticket?',
    'See you at {event}?',
  ];
}

/// Picks the splash sentences. Pure Dart: the clock, the randomness and the
/// language are given, so every case is tested deterministically.
class SplashMessages {
  const SplashMessages({required this.french});

  final bool french;

  /// What may be shown now: generic sentences, weekend ones on Friday,
  /// Saturday and Sunday only, and event ones when an event is known.
  List<String> candidates({required DateTime now, String? eventTitle}) {
    final weekend = now.weekday >= DateTime.friday;
    return [
      ...(french ? SplashTexts.genericFr : SplashTexts.genericEn),
      if (weekend) ...(french ? SplashTexts.weekendFr : SplashTexts.weekendEn),
      if (eventTitle != null)
        for (final text in french ? SplashTexts.eventFr : SplashTexts.eventEn)
          text.replaceAll('{event}', eventTitle),
    ];
  }

  /// A random sentence, never the same as [previous] twice in a row.
  String pick({
    required Random random,
    required DateTime now,
    String? eventTitle,
    String? previous,
  }) {
    final all = candidates(now: now, eventTitle: eventTitle);
    final choices = all.length > 1
        ? all.where((text) => text != previous).toList()
        : all;
    return choices[random.nextInt(choices.length)];
  }
}

/// The next event "in sight": not cancelled and not started yet, soonest
/// first. `null` when there is none (generic sentences only).
String? nextEventTitle(List<CampusEvent> events, DateTime now) {
  final upcoming =
      events.where((e) => !e.isCancelled && e.startsAt.isAfter(now)).toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  return upcoming.isEmpty ? null : upcoming.first.title;
}
