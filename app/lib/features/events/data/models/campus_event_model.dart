import '../../domain/entities/campus_event.dart';

/// The data-layer version of [CampusEvent]: it knows the JSON of the API
/// (`toEventDto` in api/src/modules/events/event.model.ts).
class CampusEventModel extends CampusEvent {
  const CampusEventModel({
    required super.id,
    required super.clubId,
    required super.title,
    required super.description,
    required super.location,
    required super.startsAt,
    required super.endsAt,
    required super.capacity,
    required super.confirmedCount,
    required super.seatsLeft,
    required super.status,
    super.posterUrl,
    super.guests,
    super.dressCode,
    super.category,
  });

  /// The same event as a model, e.g. to save it on the device.
  factory CampusEventModel.fromEntity(CampusEvent event) =>
      event is CampusEventModel
      ? event
      : CampusEventModel(
          id: event.id,
          clubId: event.clubId,
          title: event.title,
          description: event.description,
          location: event.location,
          startsAt: event.startsAt,
          endsAt: event.endsAt,
          capacity: event.capacity,
          confirmedCount: event.confirmedCount,
          seatsLeft: event.seatsLeft,
          status: event.status,
          posterUrl: event.posterUrl,
          guests: event.guests,
          dressCode: event.dressCode,
          category: event.category,
        );

  /// Like [fromJson], but returns `null` instead of throwing when [json] is
  /// not a COMPLETE event (e.g. a summary with only a title). Used for the
  /// event embedded in a ticket: the caller then loads the event itself.
  static CampusEventModel? tryFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    bool isText(String key) => json[key] is String;
    bool isDate(String key) =>
        isText(key) && DateTime.tryParse(json[key] as String) != null;
    bool isOptionalInt(String key) => json[key] == null || json[key] is int;
    final complete =
        isText('id') &&
        isText('clubId') &&
        isText('title') &&
        isText('location') &&
        isText('status') &&
        isDate('startsAt') &&
        isDate('endsAt') &&
        json['confirmedCount'] is int &&
        isOptionalInt('capacity') &&
        isOptionalInt('seatsLeft') &&
        (json['description'] == null || json['description'] is String);
    return complete ? CampusEventModel.fromJson(json) : null;
  }

  factory CampusEventModel.fromJson(Map<String, dynamic> json) {
    return CampusEventModel(
      id: json['id'] as String,
      clubId: json['clubId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      location: json['location'] as String,
      // The API sends UTC ISO-8601 dates; the app displays local time.
      startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
      endsAt: DateTime.parse(json['endsAt'] as String).toLocal(),
      capacity: json['capacity'] as int?,
      confirmedCount: json['confirmedCount'] as int,
      seatsLeft: json['seatsLeft'] as int?,
      status: json['status'] as String,
      // Optional (proposed to Member 2): a missing or wrongly typed value is
      // ignored, so an old device cache or an older API still works.
      posterUrl: _webAddress(json['posterUrl']),
      guests: _texts(json['guests']),
      dressCode: _text(json['dressCode']),
      category: _text(json['category']),
    );
  }

  /// A non-blank string, trimmed; anything else is `null`.
  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  /// The non-blank strings of a list; anything else is an empty list.
  static List<String> _texts(Object? value) =>
      value is List ? [for (final item in value) ?_text(item)] : const [];

  /// Only http(s) addresses are displayed (no file:, data:, javascript:...).
  static String? _webAddress(Object? value) {
    final text = _text(value);
    final uri = text == null ? null : Uri.tryParse(text);
    final isWeb =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    return isWeb ? text : null;
  }

  /// Same shape as the API, so the device cache is read with [fromJson].
  Map<String, dynamic> toJson() => {
    'id': id,
    'clubId': clubId,
    'title': title,
    'description': description,
    'location': location,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'endsAt': endsAt.toUtc().toIso8601String(),
    'capacity': capacity,
    'confirmedCount': confirmedCount,
    'seatsLeft': seatsLeft,
    'status': status,
    'posterUrl': ?posterUrl,
    if (guests.isNotEmpty) 'guests': guests,
    'dressCode': ?dressCode,
    'category': ?category,
  };
}
