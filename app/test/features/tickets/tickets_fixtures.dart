import 'package:eventpass/features/tickets/domain/entities/ticket.dart';

import '../events/events_fixtures.dart';

Ticket testTicket(
  String id, {
  String status = 'confirmed',
  int? waitlistPosition,
  DateTime? checkedInAt,
  bool withEvent = true,
}) {
  return Ticket(
    id: id,
    eventId: 'event-$id',
    clubId: 'club-1',
    status: status,
    waitlistPosition: waitlistPosition,
    createdAt: DateTime(2026, 11, 20),
    checkedInAt: checkedInAt,
    event: withEvent ? testEvent('event-$id') : null,
  );
}

/// One ticket as the API sends it (`toTicketDto`).
Map<String, dynamic> ticketJson(
  String id, {
  String eventId = 'e1',
  String status = 'confirmed',
  int? waitlistPosition,
}) => {
  'id': id,
  'eventId': eventId,
  'clubId': 'club-1',
  'status': status,
  'waitlistPosition': waitlistPosition,
  'createdAt': '2026-11-20T10:00:00.000Z',
  'confirmedAt': status == 'confirmed' ? '2026-11-20T10:00:00.000Z' : null,
  'cancelledAt': null,
  'checkedInAt': null,
};
