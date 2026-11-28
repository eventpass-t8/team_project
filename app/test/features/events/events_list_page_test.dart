import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:eventpass/features/events/domain/entities/campus_event.dart';
import 'package:eventpass/features/events/presentation/bloc/events_bloc.dart';
import 'package:eventpass/features/events/presentation/pages/events_list_page.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/features/events/presentation/widgets/week_carousel.dart';
import 'package:eventpass/features/settings/domain/entities/theme_preference.dart';
import 'package:eventpass/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'events_fixtures.dart';

class MockEventsBloc extends MockBloc<EventsEvent, EventsState>
    implements EventsBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockThemeCubit extends MockCubit<ThemePreference> implements ThemeCubit {}

// Widget tests: the page draws the four states of F7 (and the offline banner
// of F9) from the bloc state, and turns taps into bloc events.
void main() {
  late MockEventsBloc bloc;

  setUp(() => bloc = MockEventsBloc());

  Finder inCard(String text) =>
      find.descendant(of: find.byType(EventCard), matching: find.text(text));

  Future<void> pump(
    WidgetTester tester,
    EventsState state, {
    DateTime? now,
  }) async {
    // A tall phone screen: the redesigned home (greeting, "This week",
    // picture cards) is longer than the default 800x600 test window.
    tester.view.physicalSize = const Size(1170, 7200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    when(() => bloc.state).thenReturn(state);
    final auth = MockAuthBloc();
    when(() => auth.state).thenReturn(const Unauthenticated());
    await tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: auth),
            BlocProvider<ThemeCubit>(
              create: (_) {
                final theme = MockThemeCubit();
                when(() => theme.state).thenReturn(ThemePreference.system);
                return theme;
              },
            ),
            BlocProvider<EventsBloc>.value(value: bloc),
          ],
          // A fixed clock: "this week" does not depend on the test date.
          child: EventsListPage(now: () => now ?? DateTime.utc(2027)),
        ),
      ),
    );
  }

  testWidgets('loading with nothing to show: a spinner', (tester) async {
    await pump(tester, const EventsState(status: EventsStatus.loading));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('error: the message and a Retry button that reloads', (
    tester,
  ) async {
    await pump(
      tester,
      const EventsState(
        status: EventsStatus.failure,
        failure: NetworkFailure('Cannot reach the server.'),
      ),
    );

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(() => bloc.add(const EventsRefreshed())).called(1);
  });

  testWidgets('empty: a message instead of a blank screen', (tester) async {
    await pump(tester, const EventsState(status: EventsStatus.success));

    expect(find.text('No events yet'), findsOneWidget);
  });

  testWidgets('empty search: says what was searched', (tester) async {
    await pump(
      tester,
      const EventsState(status: EventsStatus.success, query: 'jazz'),
    );

    expect(find.text('No events match "jazz"'), findsOneWidget);
  });

  testWidgets('content: one card per event with its places', (tester) async {
    await pump(
      tester,
      EventsState(
        status: EventsStatus.success,
        events: [
          testEvent('a', title: 'Jazz night', seatsLeft: 3),
          testEvent('b', title: 'Open mic', seatsLeft: 0),
          testEvent('c', title: 'Career fair', seatsLeft: null),
        ],
      ),
    );

    expect(inCard('Jazz night'), findsOneWidget);
    expect(find.text('3 places left'), findsOneWidget);
    expect(find.text('Full · waiting list'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('offline start: the cached list with an offline banner', (
    tester,
  ) async {
    await pump(
      tester,
      EventsState(
        status: EventsStatus.success,
        events: [testEvent('a', title: 'Jazz night')],
        cachedAt: DateTime(2026, 11, 25, 9, 30),
        failure: const NetworkFailure(),
      ),
    );

    expect(inCard('Jazz night'), findsOneWidget);
    expect(find.textContaining('Offline.'), findsOneWidget);
  });

  testWidgets('typing in the search box sends EventsSearchChanged', (
    tester,
  ) async {
    await pump(tester, const EventsState(status: EventsStatus.success));

    await tester.enterText(find.byType(TextField), 'music');
    verify(() => bloc.add(const EventsSearchChanged('music'))).called(1);
  });

  group('"This week" carousel', () {
    // The test events start on 1 Dec 2026, 18:00 UTC.
    final weekBefore = DateTime.utc(2026, 11, 28, 12);
    final state = EventsState(
      status: EventsStatus.success,
      events: [
        testEvent('a', title: 'Jazz night'),
        testEvent('b', title: 'Open mic'),
      ],
    );

    testWidgets('events of the next 7 days: cards with a button and dots', (
      tester,
    ) async {
      await pump(tester, state, now: weekBefore);

      expect(find.text('This week'), findsOneWidget);
      expect(find.byType(WeekCarousel), findsOneWidget);
      expect(find.text('See event'), findsWidgets);
      expect(find.bySemanticsLabel('Card 1 of 2'), findsOneWidget);
    });

    testWidgets('nothing this week: no carousel', (tester) async {
      await pump(tester, state); // clock in 2027: everything is past

      expect(find.byType(WeekCarousel), findsNothing);
      expect(find.text('All events'), findsOneWidget);
    });

    testWidgets('during a search: no carousel (the user looks for one)', (
      tester,
    ) async {
      await pump(
        tester,
        EventsState(
          status: EventsStatus.success,
          query: 'jazz',
          events: [testEvent('a', title: 'Jazz night')],
        ),
        now: weekBefore,
      );

      expect(find.byType(WeekCarousel), findsNothing);
      expect(inCard('Jazz night'), findsOneWidget);
    });
  });

  group('eventsOfTheWeek (pure)', () {
    final now = DateTime.utc(2026, 11, 28, 12);

    test('next 7 days only, soonest first, never cancelled', () {
      final soon = testEvent('soon'); // 1 Dec
      final cancelled = CampusEvent(
        id: 'x',
        clubId: 'club-1',
        title: 'Cancelled',
        description: '',
        location: 'A',
        startsAt: DateTime.utc(2026, 11, 29),
        endsAt: DateTime.utc(2026, 11, 29, 2),
        capacity: null,
        confirmedCount: 0,
        seatsLeft: null,
        status: 'cancelled',
      );
      final later = CampusEvent(
        id: 'later',
        clubId: 'club-1',
        title: 'Later',
        description: '',
        location: 'A',
        startsAt: DateTime.utc(2026, 12, 20),
        endsAt: DateTime.utc(2026, 12, 20, 2),
        capacity: null,
        confirmedCount: 0,
        seatsLeft: null,
        status: 'published',
      );
      final running = CampusEvent(
        id: 'running',
        clubId: 'club-1',
        title: 'Running',
        description: '',
        location: 'A',
        startsAt: DateTime.utc(2026, 11, 28, 10),
        endsAt: DateTime.utc(2026, 11, 28, 14),
        capacity: null,
        confirmedCount: 0,
        seatsLeft: null,
        status: 'published',
      );

      expect(
        eventsOfTheWeek([
          later,
          soon,
          cancelled,
          running,
        ], now).map((e) => e.id),
        ['running', 'soon'],
      );
    });
  });
}
