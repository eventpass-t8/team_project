import 'package:eventpass/features/events/presentation/validation/event_form_validators.dart';
import 'package:flutter_test/flutter_test.dart';

// The client-side rules mirror createEventSchema of the API (F10).
void main() {
  test('title: 3 to 120 characters, spaces ignored', () {
    expect(validateTitle('  ab '), isNotNull);
    expect(validateTitle('Jazz'), isNull);
    expect(validateTitle('x' * 121), isNotNull);
  });

  test('location: required, at most 200', () {
    expect(validateLocation('   '), isNotNull);
    expect(validateLocation('Main hall'), isNull);
    expect(validateLocation('x' * 201), isNotNull);
  });

  test('capacity: empty = unlimited, otherwise a whole number >= 1', () {
    expect(validateCapacity(''), isNull);
    expect(parseCapacity(''), isNull);
    expect(validateCapacity('40'), isNull);
    expect(parseCapacity(' 40 '), 40);
    expect(validateCapacity('0'), isNotNull);
    expect(validateCapacity('2.5'), isNotNull);
    expect(validateCapacity('abc'), isNotNull);
  });

  group('dates', () {
    final now = DateTime(2026, 11, 26, 12);

    test('both required', () {
      final errors = validateDates(
        startsAt: null,
        endsAt: null,
        isNew: true,
        now: now,
      );
      expect(errors.keys, containsAll(['startsAt', 'endsAt']));
    });

    test('a NEW event must start in the future', () {
      final errors = validateDates(
        startsAt: now.subtract(const Duration(hours: 1)),
        endsAt: now.add(const Duration(hours: 1)),
        isNew: true,
        now: now,
      );
      expect(errors.keys, ['startsAt']);
    });

    test('an edited event may have started (only the order is checked)', () {
      final errors = validateDates(
        startsAt: now.subtract(const Duration(hours: 1)),
        endsAt: now.add(const Duration(hours: 1)),
        isNew: false,
        now: now,
      );
      expect(errors, isEmpty);
    });

    test('the end must be after the start', () {
      final start = now.add(const Duration(days: 1));
      final errors = validateDates(
        startsAt: start,
        endsAt: start,
        isNew: true,
        now: now,
      );
      expect(errors.keys, ['endsAt']);
    });
  });
}
