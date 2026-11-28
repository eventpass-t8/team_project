// Client-side checks of the event form (F10). They mirror the API rules
// (createEventSchema in api/src/modules/events/event.schemas.ts) so most
// mistakes are caught before a request; the server checks everything again.
// Pure functions: unit-tested without widgets.

String? validateTitle(String? value) {
  final text = value?.trim() ?? '';
  if (text.length < 3) return 'At least 3 characters';
  if (text.length > 120) return 'At most 120 characters';
  return null;
}

String? validateLocation(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Where does it take place?';
  if (text.length > 200) return 'At most 200 characters';
  return null;
}

String? validateDescription(String? value) {
  if ((value?.trim().length ?? 0) > 2000) return 'At most 2000 characters';
  return null;
}

/// Empty = unlimited places.
String? validateCapacity(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final number = int.tryParse(text);
  if (number == null) return 'A whole number, or empty for unlimited';
  if (number < 1) return 'At least 1 place';
  if (number > 100000) return 'At most 100000 places';
  return null;
}

/// `null` = unlimited.
int? parseCapacity(String value) =>
    value.trim().isEmpty ? null : int.parse(value.trim());

/// Errors of the two dates, by field name (same keys as the API).
Map<String, String> validateDates({
  required DateTime? startsAt,
  required DateTime? endsAt,
  required bool isNew,
  required DateTime now,
}) {
  return {
    if (startsAt == null)
      'startsAt': 'Choose the start'
    else if (isNew && !startsAt.isAfter(now))
      'startsAt': 'The event must start in the future',
    if (endsAt == null)
      'endsAt': 'Choose the end'
    else if (startsAt != null && !endsAt.isAfter(startsAt))
      'endsAt': 'The event must end after it starts',
  };
}
