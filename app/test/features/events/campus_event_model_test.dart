import 'package:eventpass/features/events/data/models/campus_event_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'events_fixtures.dart';

void main() {
  test('fromJson reads the API format (toEventDto)', () {
    final event = CampusEventModel.fromJson(eventJson('a'));

    expect(event.id, 'a');
    expect(event.title, 'Event a');
    expect(event.startsAt.toUtc(), DateTime.utc(2026, 12, 1, 18));
    expect(event.capacity, 50);
    expect(event.seatsLeft, 47);
    expect(event.isFull, isFalse);
    expect(event.isUnlimited, isFalse);
  });

  test('capacity null = unlimited places', () {
    final event = CampusEventModel.fromJson(eventJson('a', capacity: null));

    expect(event.isUnlimited, isTrue);
    expect(event.seatsLeft, isNull);
    expect(event.isFull, isFalse);
  });

  test('toJson then fromJson gives the same event (device cache)', () {
    final event = CampusEventModel.fromJson(eventJson('a'));

    expect(CampusEventModel.fromJson(event.toJson()), event);
  });

  group('optional fields proposed to Member 2', () {
    test('absent (API of today, or an old device cache): hidden', () {
      final event = CampusEventModel.fromJson(eventJson('a'));

      expect(event.posterUrl, isNull);
      expect(event.guests, isEmpty);
      expect(event.dressCode, isNull);
      expect(event.category, isNull);
    });

    test('present: read as sent', () {
      final event = CampusEventModel.fromJson({
        ...eventJson('a'),
        'posterUrl': 'https://cdn.example.com/poster.jpg',
        'guests': ['DJ Kora', 'The Strings'],
        'dressCode': 'All white',
        'category': 'Concert',
      });

      expect(event.posterUrl, 'https://cdn.example.com/poster.jpg');
      expect(event.guests, ['DJ Kora', 'The Strings']);
      expect(event.dressCode, 'All white');
      expect(event.category, 'Concert');
    });

    test('null, blank or wrongly typed values are ignored', () {
      final event = CampusEventModel.fromJson({
        ...eventJson('a'),
        'posterUrl': null,
        'guests': ['  ', 42, 'Ayo '],
        'dressCode': '   ',
        'category': 7,
      });

      expect(event.posterUrl, isNull);
      expect(event.guests, ['Ayo']);
      expect(event.dressCode, isNull);
      expect(event.category, isNull);
    });

    test('a poster that is not an http(s) address is not displayed', () {
      for (final url in [
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:image/png;base64,AAAA',
        'not a url',
      ]) {
        final event = CampusEventModel.fromJson({
          ...eventJson('a'),
          'posterUrl': url,
        });
        expect(event.posterUrl, isNull, reason: url);
      }
    });

    test('they survive the device cache (toJson then fromJson)', () {
      final event = CampusEventModel.fromJson({
        ...eventJson('a'),
        'posterUrl': 'https://cdn.example.com/poster.jpg',
        'guests': ['DJ Kora'],
        'dressCode': 'All white',
        'category': 'Concert',
      });

      expect(CampusEventModel.fromJson(event.toJson()), event);
    });
  });

  group('tryFromJson (event embedded in a ticket)', () {
    test('a complete event is read', () {
      expect(CampusEventModel.tryFromJson(eventJson('a'))?.id, 'a');
    });

    test('a summary (title, startsAt, location only) is refused', () {
      expect(
        CampusEventModel.tryFromJson({
          'title': 'Jazz night',
          'startsAt': '2026-12-01T18:00:00.000Z',
          'location': 'Main hall',
        }),
        isNull,
      );
    });

    test('not an object, or a bad date: refused (no crash)', () {
      expect(CampusEventModel.tryFromJson(null), isNull);
      expect(CampusEventModel.tryFromJson('e1'), isNull);
      expect(
        CampusEventModel.tryFromJson({...eventJson('a'), 'startsAt': 'soon'}),
        isNull,
      );
    });
  });
}
