import 'package:eventpass/features/events/domain/entities/campus_event.dart';
import 'package:eventpass/features/events/presentation/widgets/event_extra_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'events_fixtures.dart';

CampusEvent withExtras({
  List<String> guests = const [],
  String? dressCode,
  String? category,
}) {
  final e = testEvent('e1');
  return CampusEvent(
    id: e.id,
    clubId: e.clubId,
    title: e.title,
    description: e.description,
    location: e.location,
    startsAt: e.startsAt,
    endsAt: e.endsAt,
    capacity: e.capacity,
    confirmedCount: e.confirmedCount,
    seatsLeft: e.seatsLeft,
    status: e.status,
    guests: guests,
    dressCode: dressCode,
    category: category,
  );
}

void main() {
  Future<void> pump(WidgetTester tester, CampusEvent event) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              EventPoster(event: event),
              EventCategoryChip(event: event),
              EventExtraInfo(event: event),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('fields absent (API of today): nothing is drawn', (tester) async {
    await pump(tester, testEvent('e1'));

    expect(find.byType(Image), findsNothing);
    expect(find.byType(Chip), findsNothing);
    expect(find.text('Dress code'), findsNothing);
    expect(find.textContaining('Guest'), findsNothing);
  });

  testWidgets('fields present: shown as sent', (tester) async {
    await pump(
      tester,
      withExtras(
        guests: ['DJ Kora', 'The Strings'],
        dressCode: 'All white',
        category: 'Concert',
      ),
    );

    expect(find.text('Concert'), findsOneWidget);
    expect(find.text('Dress code'), findsOneWidget);
    expect(find.text('All white'), findsOneWidget);
    expect(find.text('Guests'), findsOneWidget);
    expect(find.text('DJ Kora, The Strings'), findsOneWidget);
  });

  testWidgets('one guest: singular label', (tester) async {
    await pump(tester, withExtras(guests: ['DJ Kora']));

    expect(find.text('Guest'), findsOneWidget);
  });
}
