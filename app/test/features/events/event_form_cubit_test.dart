import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/events/domain/entities/event_draft.dart';
import 'package:eventpass/features/events/domain/repositories/events_repository.dart';
import 'package:eventpass/features/events/domain/usecases/events_usecases.dart';
import 'package:eventpass/features/events/presentation/cubit/event_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'events_fixtures.dart';

class MockEventsRepository extends Mock implements EventsRepository {}

void main() {
  late MockEventsRepository repository;
  final event = testEvent('e1');
  final draft = EventDraft(
    title: '  Jazz night  ',
    description: 'Dress code: black',
    location: 'Main hall',
    startsAt: DateTime(2026, 12, 1, 18),
    endsAt: DateTime(2026, 12, 1, 22),
    capacity: 40,
  );
  final trimmed = EventDraft(
    title: 'Jazz night',
    description: 'Dress code: black',
    location: 'Main hall',
    startsAt: DateTime(2026, 12, 1, 18),
    endsAt: DateTime(2026, 12, 1, 22),
    capacity: 40,
  );
  const invalid = ValidationFailure(
    'The request contains invalid data',
    fieldErrors: {'startsAt': 'The event must start in the future'},
  );

  EventFormCubit build() => EventFormCubit(
    getEvent: GetEvent(repository),
    createEvent: CreateEvent(repository),
    updateEvent: UpdateEvent(repository),
  );

  setUp(() {
    repository = MockEventsRepository();
    registerFallbackValue(trimmed);
  });

  blocTest<EventFormCubit, EventFormState>(
    'create: an empty form, then saved in the club (text trimmed)',
    setUp: () => when(
      () => repository.createEvent('club-1', trimmed),
    ).thenAnswer((_) async => Ok(event)),
    build: build,
    act: (cubit) async {
      cubit.startCreate('club-1');
      await cubit.submit(draft);
    },
    expect: () => [
      const EventFormReady(),
      const EventFormReady(isSubmitting: true),
      EventFormSaved(event),
    ],
  );

  blocTest<EventFormCubit, EventFormState>(
    'create refused with 422: the field errors reach the form (F10)',
    setUp: () => when(
      () => repository.createEvent(any(), any()),
    ).thenAnswer((_) async => const Err(invalid)),
    build: build,
    act: (cubit) async {
      cubit.startCreate('club-1');
      await cubit.submit(draft);
    },
    skip: 2,
    expect: () => [const EventFormReady(failure: invalid)],
    verify: (cubit) => expect(
      (cubit.state as EventFormReady).fieldErrors['startsAt'],
      'The event must start in the future',
    ),
  );

  blocTest<EventFormCubit, EventFormState>(
    'edit: loads the event to fill the form, then updates it',
    setUp: () {
      when(() => repository.getEvent('e1')).thenAnswer((_) async => Ok(event));
      when(
        () => repository.updateEvent('e1', trimmed),
      ).thenAnswer((_) async => Ok(event));
    },
    build: build,
    act: (cubit) async {
      await cubit.startEdit('e1');
      await cubit.submit(draft);
    },
    expect: () => [
      const EventFormLoading(),
      EventFormReady(initial: event),
      EventFormReady(initial: event, isSubmitting: true),
      EventFormSaved(event),
    ],
  );

  blocTest<EventFormCubit, EventFormState>(
    'edit refused with 409 (capacity below confirmed): message, form kept',
    setUp: () {
      when(() => repository.getEvent('e1')).thenAnswer((_) async => Ok(event));
      when(() => repository.updateEvent(any(), any())).thenAnswer(
        (_) async => const Err(ServerFailure('Capacity below registrations')),
      );
    },
    build: build,
    act: (cubit) async {
      await cubit.startEdit('e1');
      await cubit.submit(draft);
    },
    skip: 3,
    expect: () => [
      EventFormReady(
        initial: event,
        failure: const ServerFailure('Capacity below registrations'),
      ),
    ],
  );

  blocTest<EventFormCubit, EventFormState>(
    'edit: the event cannot be loaded -> load failure (retry)',
    setUp: () => when(
      () => repository.getEvent('e1'),
    ).thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    act: (cubit) => cubit.startEdit('e1'),
    expect: () => [
      const EventFormLoading(),
      const EventFormLoadFailure(NetworkFailure()),
    ],
  );
}
