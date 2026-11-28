import 'package:eventpass/features/tickets/data/models/ticket_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../events/events_fixtures.dart';
import 'tickets_fixtures.dart';

void main() {
  test('fromJson reads the API ticket (no event embedded today)', () {
    final ticket = TicketModel.fromJson(
      ticketJson('t1', status: 'waitlisted', waitlistPosition: 2),
    );

    expect(ticket.id, 't1');
    expect(ticket.isWaitlisted, isTrue);
    expect(ticket.waitlistPosition, 2);
    expect(ticket.event, isNull);
    expect(ticket.canCancel, isTrue);
  });

  test('a checked-in ticket cannot be cancelled', () {
    final json = ticketJson('t1')..['checkedInAt'] = '2026-11-25T18:00:00.000Z';

    final ticket = TicketModel.fromJson(json);

    expect(ticket.isCheckedIn, isTrue);
    expect(ticket.canCancel, isFalse);
  });

  test(
    'asCancelled: status, date, no waitlist position; the rest unchanged',
    () {
      final ticket = testTicket(
        't1',
        status: 'waitlisted',
        waitlistPosition: 4,
      );
      final at = DateTime(2026, 11, 26);

      final cancelled = ticket.asCancelled(at);

      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.cancelledAt, at);
      expect(cancelled.waitlistPosition, isNull);
      expect(cancelled.event, ticket.event);
      expect(cancelled.canCancel, isFalse);
    },
  );

  group('event embedded in the ticket (requested to Member 2)', () {
    test('absent: no event, the repository loads it', () {
      expect(TicketModel.fromJson(ticketJson('t1')).event, isNull);
    });

    test('complete (same shape as toEventDto): used', () {
      final json = ticketJson('t1', eventId: 'e1')..['event'] = eventJson('e1');

      expect(TicketModel.fromJson(json).event?.title, 'Event e1');
    });

    test('incomplete (a summary): ignored instead of breaking the list', () {
      final json = ticketJson('t1', eventId: 'e1')
        ..['event'] = {'title': 'Jazz night', 'location': 'Main hall'};

      final ticket = TicketModel.fromJson(json);

      expect(ticket.id, 't1');
      expect(ticket.event, isNull);
    });

    test('the event of ANOTHER id: ignored', () {
      final json = ticketJson('t1', eventId: 'e1')..['event'] = eventJson('e2');

      expect(TicketModel.fromJson(json).event, isNull);
    });

    test('a ticket and its optional event fields survive the device copy', () {
      final json = ticketJson('t1', eventId: 'e1')
        ..['event'] = {
          ...eventJson('e1'),
          'dressCode': 'All white',
          'guests': ['DJ Kora'],
        };
      final ticket = TicketModel.fromJson(json);

      final again = TicketModel.fromJson(ticket.toJson());

      expect(again, ticket);
      expect(again.event?.dressCode, 'All white');
    });
  });
}
