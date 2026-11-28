import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/router/app_router.dart';
import 'package:eventpass/core/router/splash_gate.dart';
import 'package:eventpass/features/auth/domain/entities/user.dart';
import 'package:eventpass/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:eventpass/features/events/domain/entities/campus_event.dart';
import 'package:eventpass/features/events/domain/repositories/events_repository.dart';
import 'package:eventpass/features/events/domain/usecases/events_usecases.dart';
import 'package:eventpass/features/splash/domain/splash_messages.dart';
import 'package:eventpass/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:eventpass/features/splash/presentation/pages/splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../events/events_fixtures.dart';

class MockEventsRepository extends Mock implements EventsRepository {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

CampusEvent eventAt(String id, DateTime start, {String status = 'published'}) {
  return CampusEvent(
    id: id,
    clubId: 'c',
    title: 'Event $id',
    description: '',
    location: 'Hall',
    startsAt: start,
    endsAt: start.add(const Duration(hours: 2)),
    capacity: null,
    confirmedCount: 0,
    seatsLeft: null,
    status: status,
  );
}

void main() {
  // 25 Nov 2026 is a Wednesday, 28 Nov 2026 a Saturday.
  final wednesday = DateTime(2026, 11, 25, 10);
  final saturday = DateTime(2026, 11, 28, 10);

  group('SplashMessages (pure)', () {
    test('weekday: generic sentences only, in English', () {
      final all = const SplashMessages(
        french: false,
      ).candidates(now: wednesday);
      expect(all, SplashTexts.genericEn);
    });

    test('weekend (Friday to Sunday): the weekend sentence is added', () {
      final friday = DateTime(2026, 11, 27);
      for (final day in [friday, saturday, DateTime(2026, 11, 29)]) {
        expect(
          const SplashMessages(french: true).candidates(now: day),
          contains("C'est le week-end, tu vas où ?"),
          reason: '$day',
        );
      }
    });

    test('with a next event: its name in the sentences', () {
      final all = const SplashMessages(
        french: false,
      ).candidates(now: wednesday, eventTitle: 'Jazz night');
      expect(all, contains('Jazz night is coming. Got your ticket?'));
      expect(all, contains('See you at Jazz night?'));
    });

    test('French phone: French sentences', () {
      expect(
        const SplashMessages(french: true).candidates(now: wednesday),
        SplashTexts.genericFr,
      );
    });

    test('never the same sentence twice in a row', () {
      const messages = SplashMessages(french: false);
      final random = Random(7);
      var previous = messages.pick(random: random, now: wednesday);
      for (var i = 0; i < 50; i++) {
        final next = messages.pick(
          random: random,
          now: wednesday,
          previous: previous,
        );
        expect(next, isNot(previous));
        previous = next;
      }
    });
  });

  group('nextEventTitle (from the device cache)', () {
    test('the soonest event not started and not cancelled', () {
      final events = [
        eventAt('later', wednesday.add(const Duration(days: 5))),
        eventAt('past', wednesday.subtract(const Duration(days: 1))),
        eventAt(
          'cancelled',
          wednesday.add(const Duration(days: 1)),
          status: 'cancelled',
        ),
        eventAt('next', wednesday.add(const Duration(days: 2))),
      ];
      expect(nextEventTitle(events, wednesday), 'Event next');
    });

    test('nothing valid: null (generic sentences only)', () {
      expect(nextEventTitle(const [], wednesday), isNull);
      expect(
        nextEventTitle([
          eventAt('past', wednesday.subtract(const Duration(hours: 1))),
        ], wednesday),
        isNull,
      );
    });
  });

  group('SplashCubit', () {
    late MockEventsRepository events;

    setUp(() => events = MockEventsRepository());

    SplashCubit build() => SplashCubit(
      getCachedEvents: GetCachedEvents(events),
      random: Random(1),
      now: () => wednesday,
    );

    test('start: a sentence at once', () {
      final cubit = build()..start(french: false);
      expect(SplashTexts.genericEn, contains(cubit.state.message));
    });

    blocTest<SplashCubit, SplashState>(
      'signed in with a cache: the next event is known',
      setUp: () => when(() => events.getCachedEvents()).thenAnswer(
        (_) async => (
          events: [eventAt('a', wednesday.add(const Duration(days: 1)))],
          savedAt: wednesday,
        ),
      ),
      build: build,
      act: (cubit) => cubit.onAuthenticated(),
      verify: (cubit) => expect(cubit.state.eventTitle, 'Event a'),
    );

    blocTest<SplashCubit, SplashState>(
      'no cache: no event (generic sentences)',
      setUp: () =>
          when(() => events.getCachedEvents()).thenAnswer((_) async => null),
      build: build,
      act: (cubit) => cubit.onAuthenticated(),
      expect: () => <SplashState>[],
    );
  });

  group('authRedirect with the splash gate (pure)', () {
    const ada = User(id: 'u1', name: 'Ada', email: 'ada@example.com');

    test('minimum time not over: stay on the splash, whatever the session', () {
      for (final state in [
        const Authenticated(ada),
        const Unauthenticated(),
        const AuthInitial(),
      ]) {
        expect(
          authRedirect(state, AppRoutes.splash, splashFinished: false),
          isNull,
        );
      }
    });

    test('minimum time over: the usual rules', () {
      expect(
        authRedirect(const Authenticated(ada), AppRoutes.splash),
        AppRoutes.home,
      );
      expect(
        authRedirect(const Unauthenticated(), AppRoutes.splash),
        AppRoutes.login,
      );
    });
  });

  group('SplashPage', () {
    late MockEventsRepository events;
    late MockAuthBloc auth;

    setUp(() {
      events = MockEventsRepository();
      auth = MockAuthBloc();
      when(() => auth.state).thenReturn(const AuthInitial());
      when(() => events.getCachedEvents()).thenAnswer((_) async => null);
    });

    Future<void> pump(WidgetTester tester, SplashGate gate) {
      return tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: auth),
              BlocProvider(
                create: (_) => SplashCubit(
                  getCachedEvents: GetCachedEvents(events),
                  random: Random(3),
                  now: () => wednesday,
                ),
              ),
            ],
            child: SplashPage(gate: gate, languageCode: 'en'),
          ),
        ),
      );
    }

    testWidgets('the gate opens after the minimum time, not before', (
      tester,
    ) async {
      final gate = SplashGate();
      await pump(tester, gate);

      expect(find.text('YorPass'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2400));
      expect(gate.finished, isFalse);
      await tester.pump(const Duration(milliseconds: 200));
      expect(gate.finished, isTrue);
    });

    testWidgets('a tap opens the gate at once', (tester) async {
      final gate = SplashGate();
      await pump(tester, gate);

      await tester.tap(find.byType(SplashPage));
      expect(gate.finished, isTrue);
    });

    testWidgets('the sentence changes every 1.5 s', (tester) async {
      final gate = SplashGate();
      await pump(tester, gate);
      String shown() => tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .firstWhere(SplashTexts.genericEn.contains)!;

      final first = shown();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 400));
      expect(shown(), isNot(first));
    });

    testWidgets('no timer left once the page is closed', (tester) async {
      await pump(tester, SplashGate());
      await tester.pumpWidget(const SizedBox());
      // flutter_test fails the test by itself if a timer is still pending.
    });

    testWidgets('signed in: the next event from the cache is used', (
      tester,
    ) async {
      when(() => auth.state).thenReturn(const Authenticated(ada));
      when(() => events.getCachedEvents()).thenAnswer(
        (_) async => (events: [testEvent('e1')], savedAt: wednesday),
      );
      await pump(tester, SplashGate());
      await tester.pump();

      verify(() => events.getCachedEvents()).called(1);
    });
  });
}

const ada = User(id: 'u1', name: 'Ada', email: 'ada@example.com');
