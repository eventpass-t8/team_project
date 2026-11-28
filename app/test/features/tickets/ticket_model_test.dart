import 'package:eventpass/features/tickets/data/models/ticket_model.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
