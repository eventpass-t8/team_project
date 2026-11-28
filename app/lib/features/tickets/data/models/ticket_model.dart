import '../../../events/data/models/campus_event_model.dart';
import '../../../events/domain/entities/campus_event.dart';
import '../../domain/entities/ticket.dart';

/// JSON of a ticket (`toTicketDto` in api/src/modules/tickets).
class TicketModel extends Ticket {
  const TicketModel({
    required super.id,
    required super.eventId,
    required super.clubId,
    required super.status,
    required super.waitlistPosition,
    required super.createdAt,
    super.confirmedAt,
    super.cancelledAt,
    super.checkedInAt,
    super.event,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final event = json['event'];
    return TicketModel(
      id: json['id'] as String,
      eventId: json['eventId'] as String,
      clubId: json['clubId'] as String,
      status: json['status'] as String,
      waitlistPosition: json['waitlistPosition'] as int?,
      createdAt: _date(json['createdAt'])!,
      confirmedAt: _date(json['confirmedAt']),
      cancelledAt: _date(json['cancelledAt']),
      checkedInAt: _date(json['checkedInAt']),
      // Today the API sends only `eventId`. If Member 2 adds the event to the
      // ticket DTO (requested), it is read here and no extra call is needed.
      event: event is Map<String, dynamic>
          ? CampusEventModel.fromJson(event)
          : null,
    );
  }

  /// The same ticket with its event attached (loaded separately).
  TicketModel withEvent(CampusEvent? event) => TicketModel(
    id: id,
    eventId: eventId,
    clubId: clubId,
    status: status,
    waitlistPosition: waitlistPosition,
    createdAt: createdAt,
    confirmedAt: confirmedAt,
    cancelledAt: cancelledAt,
    checkedInAt: checkedInAt,
    event: event,
  );

  /// Same shape as the API (plus the event), so the device copy of
  /// "My tickets" is read back with [fromJson].
  Map<String, dynamic> toJson() => {
    'id': id,
    'eventId': eventId,
    'clubId': clubId,
    'status': status,
    'waitlistPosition': waitlistPosition,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'confirmedAt': confirmedAt?.toUtc().toIso8601String(),
    'cancelledAt': cancelledAt?.toUtc().toIso8601String(),
    'checkedInAt': checkedInAt?.toUtc().toIso8601String(),
    if (event != null) 'event': CampusEventModel.fromEntity(event!).toJson(),
  };

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.parse(value).toLocal() : null;
}
