import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/clubs/domain/entities/club.dart';
import 'package:eventpass/features/clubs/domain/repositories/clubs_repository.dart';
import 'package:eventpass/features/clubs/domain/usecases/clubs_usecases.dart';
import 'package:eventpass/features/events/domain/repositories/events_repository.dart';
import 'package:eventpass/features/events/domain/usecases/events_usecases.dart';
import 'package:eventpass/features/events/presentation/cubit/event_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'events_fixtures.dart';

class MockEventsRepository extends Mock implements EventsRepository {}

class MockClubsRepository extends Mock implements ClubsRepository {}

void main() {
  late MockEventsRepository events;
  late MockClubsRepository clubs;
  final event = testEvent('e1');
  const organizerClub = Club(
    id: 'club-1',
    name: 'Music Club',
    description: '',
    status: 'active',
    myRole: 'organizer',
  );
  const visitorClub = Club(
    id: 'club-1',
    name: 'Music Club',
    description: '',
    status: 'active',
    myRole: null,
  );
  const notFound = ServerFailure('Event not found');

  EventDetailCubit build() => EventDetailCubit(
    getEvent: GetEvent(events),
    getClub: GetClub(clubs),
    cancelEvent: CancelEvent(events),
  );

  setUp(() {
    events = MockEventsRepository();
    clubs = MockClubsRepository();
  });

  blocTest<EventDetailCubit, EventDetailState>(
    'an organizer of the club gets the event and may manage it',
    setUp: () {
      when(() => events.getEvent('e1')).thenAnswer((_) async => Ok(event));
      when(
        () => clubs.getClub('club-1'),
      ).thenAnswer((_) async => const Ok(organizerClub));
    },
    build: build,
    act: (cubit) => cubit.load('e1'),
    expect: () => [
      const EventDetailLoading(),
      EventDetailLoaded(event: event, club: organizerClub),
    ],
    verify: (cubit) =>
        expect((cubit.state as EventDetailLoaded).canManage, isTrue),
  );

  blocTest<EventDetailCubit, EventDetailState>(
    'a student (no role) sees the event, without the organizer actions',
    setUp: () {
      when(() => events.getEvent('e1')).thenAnswer((_) async => Ok(event));
      when(
        () => clubs.getClub('club-1'),
      ).thenAnswer((_) async => const Ok(visitorClub));
    },
    build: build,
    act: (cubit) => cubit.load('e1'),
    skip: 1,
    expect: () => [EventDetailLoaded(event: event, club: visitorClub)],
    verify: (cubit) =>
        expect((cubit.state as EventDetailLoaded).canManage, isFalse),
  );

  blocTest<EventDetailCubit, EventDetailState>(
    'the club fails to load: the event is still shown (no actions)',
    setUp: () {
      when(() => events.getEvent('e1')).thenAnswer((_) async => Ok(event));
      when(
        () => clubs.getClub('club-1'),
      ).thenAnswer((_) async => const Err(NetworkFailure()));
    },
    build: build,
    act: (cubit) => cubit.load('e1'),
    skip: 1,
    expect: () => [EventDetailLoaded(event: event, club: null)],
  );

  blocTest<EventDetailCubit, EventDetailState>(
    'the event fails to load: the error state',
    setUp: () => when(
      () => events.getEvent('e1'),
    ).thenAnswer((_) async => const Err(notFound)),
    build: build,
    act: (cubit) => cubit.load('e1'),
    expect: () => [
      const EventDetailLoading(),
      const EventDetailFailure(notFound),
    ],
  );

  group('cancelEvent (organizer)', () {
    final loaded = EventDetailLoaded(event: event, club: organizerClub);

    blocTest<EventDetailCubit, EventDetailState>(
      'success: reloads the event (now cancelled)',
      setUp: () {
        when(
          () => events.cancelEvent('e1'),
        ).thenAnswer((_) async => const Ok(null));
        when(() => events.getEvent('e1')).thenAnswer((_) async => Ok(event));
        when(
          () => clubs.getClub('club-1'),
        ).thenAnswer((_) async => const Ok(organizerClub));
      },
      build: build,
      seed: () => loaded,
      act: (cubit) => cubit.cancelEvent(),
      expect: () => [
        loaded.copyWith(isCancelling: true),
        const EventDetailLoading(),
        loaded,
      ],
      verify: (_) => verify(() => events.cancelEvent('e1')).called(1),
    );

    blocTest<EventDetailCubit, EventDetailState>(
      'failure (e.g. 403): the event stays, with the reason',
      setUp: () => when(
        () => events.cancelEvent('e1'),
      ).thenAnswer((_) async => const Err(ServerFailure('Forbidden'))),
      build: build,
      seed: () => loaded,
      act: (cubit) => cubit.cancelEvent(),
      expect: () => [
        loaded.copyWith(isCancelling: true),
        loaded.copyWith(actionFailure: const ServerFailure('Forbidden')),
      ],
    );
  });

  group('who may scan tickets at the door', () {
    EventDetailLoaded loadedWith(String? role) => EventDetailLoaded(
      event: event,
      club: Club(
        id: 'club-1',
        name: 'Music Club',
        description: '',
        status: 'active',
        myRole: role,
      ),
    );

    test('organizer: manage and scan', () {
      expect(loadedWith('organizer').canManage, isTrue);
      expect(loadedWith('organizer').canScan, isTrue);
    });

    test('door staff: scan only', () {
      expect(loadedWith('staff').canManage, isFalse);
      expect(loadedWith('staff').canScan, isTrue);
    });

    test('attendee, or club not loaded: neither', () {
      expect(loadedWith(null).canScan, isFalse);
      expect(EventDetailLoaded(event: event, club: null).canScan, isFalse);
    });
  });
}
