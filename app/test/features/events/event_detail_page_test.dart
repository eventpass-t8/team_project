import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/features/clubs/domain/entities/club.dart';
import 'package:eventpass/features/events/domain/entities/campus_event.dart';
import 'package:eventpass/features/events/presentation/cubit/event_detail_cubit.dart';
import 'package:eventpass/features/events/presentation/pages/event_detail_page.dart';
import 'package:eventpass/features/tickets/presentation/cubit/registration_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../tickets/tickets_fixtures.dart';
import 'events_fixtures.dart';

class MockEventDetailCubit extends MockCubit<EventDetailState>
    implements EventDetailCubit {}

class MockRegistrationCubit extends MockCubit<RegistrationState>
    implements RegistrationCubit {}

Club clubWith(String? role) => Club(
  id: 'club-1',
  name: 'Music Club',
  description: '',
  status: 'active',
  myRole: role,
);

CampusEvent cancelledEvent() {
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
    status: 'cancelled',
  );
}

void main() {
  late MockEventDetailCubit detail;
  late MockRegistrationCubit registration;

  setUp(() {
    detail = MockEventDetailCubit();
    registration = MockRegistrationCubit();
    when(() => registration.state).thenReturn(const RegistrationIdle());
    when(() => detail.refresh()).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, EventDetailState state) {
    when(() => detail.state).thenReturn(state);
    return tester.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<EventDetailCubit>.value(value: detail),
            BlocProvider<RegistrationCubit>.value(value: registration),
          ],
          child: const EventDetailPage(eventId: 'e1'),
        ),
      ),
    );
  }

  EventDetailLoaded loaded({
    CampusEvent? event,
    String? role,
    bool isOver = false,
    Failure? refreshFailure,
  }) => EventDetailLoaded(
    event: event ?? testEvent('e1'),
    club: clubWith(role),
    isOver: isOver,
    refreshFailure: refreshFailure,
  );

  group('registration area', () {
    testWidgets('open event: Register, and a tap registers', (tester) async {
      when(() => registration.register('e1')).thenAnswer((_) async {});
      await pump(tester, loaded());

      await tester.tap(find.text('Register'));

      verify(() => registration.register('e1')).called(1);
    });

    testWidgets('full event: "Join the waiting list"', (tester) async {
      await pump(tester, loaded(event: testEvent('e1', seatsLeft: 0)));

      expect(find.text('Join the waiting list'), findsOneWidget);
      expect(find.text('Register'), findsNothing);
    });

    testWidgets('already registered: the ticket instead of the button', (
      tester,
    ) async {
      when(
        () => registration.state,
      ).thenReturn(RegistrationDone(testTicket('t1')));
      await pump(tester, loaded());

      expect(find.text('You are registered'), findsOneWidget);
      expect(find.text('Register'), findsNothing);
    });

    testWidgets('event over: says so, no button that would fail', (
      tester,
    ) async {
      await pump(tester, loaded(isOver: true));

      expect(find.text('This event is over'), findsOneWidget);
      expect(find.text('Register'), findsNothing);
    });

    testWidgets('cancelled event: cancelled card, no button', (tester) async {
      await pump(tester, loaded(event: cancelledEvent()));

      expect(find.text('This event was cancelled'), findsOneWidget);
      expect(find.text('Register'), findsNothing);
      expect(find.text('This event is over'), findsNothing);
    });

    testWidgets('after a registration: the places are reloaded', (
      tester,
    ) async {
      whenListen(
        registration,
        Stream<RegistrationState>.fromIterable([
          const RegistrationSubmitting(),
          RegistrationDone(testTicket('t1')),
        ]),
        initialState: const RegistrationIdle(),
      );
      await pump(tester, loaded());
      await tester.pump();

      verify(() => detail.refresh()).called(1);
    });

    testWidgets('an existing ticket found on opening: no extra reload', (
      tester,
    ) async {
      whenListen(
        registration,
        Stream<RegistrationState>.fromIterable([
          RegistrationDone(testTicket('t1')),
        ]),
        initialState: const RegistrationIdle(),
      );
      await pump(tester, loaded());
      await tester.pump();

      verifyNever(() => detail.refresh());
    });
  });

  group('actions by role (shown only; the API checks again)', () {
    testWidgets('organizer: scan, dashboard, edit, cancel', (tester) async {
      await pump(tester, loaded(role: 'organizer'));

      expect(find.byTooltip('Scan tickets'), findsOneWidget);
      expect(find.byTooltip('Dashboard'), findsOneWidget);
      expect(find.byTooltip('Edit event'), findsOneWidget);
      expect(find.text('Cancel this event'), findsOneWidget);
    });

    testWidgets('door staff: scan only', (tester) async {
      await pump(tester, loaded(role: 'staff'));

      expect(find.byTooltip('Scan tickets'), findsOneWidget);
      expect(find.byTooltip('Dashboard'), findsNothing);
      expect(find.byTooltip('Edit event'), findsNothing);
      expect(find.text('Cancel this event'), findsNothing);
    });

    testWidgets('attendee: none of them', (tester) async {
      await pump(tester, loaded());

      expect(find.byTooltip('Scan tickets'), findsNothing);
      expect(find.byTooltip('Dashboard'), findsNothing);
      expect(find.text('Cancel this event'), findsNothing);
    });
  });

  group('states (F7)', () {
    testWidgets('loading: spinner', (tester) async {
      await pump(tester, const EventDetailLoading());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('error: message and Retry', (tester) async {
      when(() => detail.load('e1')).thenAnswer((_) async {});
      await pump(tester, const EventDetailFailure(ServerFailure('Not found')));

      expect(find.text('Not found'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => detail.load('e1')).called(1);
    });

    testWidgets('offline after opening from a list: event + note + Retry', (
      tester,
    ) async {
      await pump(tester, loaded(refreshFailure: const NetworkFailure()));

      expect(find.text('Event e1'), findsOneWidget);
      expect(find.text('Could not refresh this event'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => detail.refresh()).called(1);
    });
  });
}
