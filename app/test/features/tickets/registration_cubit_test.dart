import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket.dart';
import 'package:eventpass/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:eventpass/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:eventpass/features/tickets/presentation/cubit/registration_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'tickets_fixtures.dart';

class MockTicketsRepository extends Mock implements TicketsRepository {}

void main() {
  late MockTicketsRepository repository;
  final confirmed = testTicket('a');
  final waitlisted = testTicket('b', status: 'waitlisted', waitlistPosition: 3);
  const closed = ServerFailure('Registration is closed');

  RegistrationCubit build() => RegistrationCubit(
    RegisterForEvent(repository),
    FindMyTicketForEvent(repository),
  );

  setUp(() => repository = MockTicketsRepository());

  blocTest<RegistrationCubit, RegistrationState>(
    'a free place: confirmed ticket',
    setUp: () => when(
      () => repository.register('e1'),
    ).thenAnswer((_) async => Ok(confirmed)),
    build: build,
    act: (cubit) => cubit.register('e1'),
    expect: () => [const RegistrationSubmitting(), RegistrationDone(confirmed)],
  );

  blocTest<RegistrationCubit, RegistrationState>(
    'event full: the server puts me on the waiting list (with my position)',
    setUp: () => when(
      () => repository.register('e1'),
    ).thenAnswer((_) async => Ok(waitlisted)),
    build: build,
    act: (cubit) => cubit.register('e1'),
    expect: () => [
      const RegistrationSubmitting(),
      RegistrationDone(waitlisted),
    ],
  );

  blocTest<RegistrationCubit, RegistrationState>(
    'refused (409 closed): the reason, and the user can try again',
    setUp: () => when(
      () => repository.register('e1'),
    ).thenAnswer((_) async => const Err(closed)),
    build: build,
    act: (cubit) => cubit.register('e1'),
    expect: () => [
      const RegistrationSubmitting(),
      const RegistrationFailed(closed),
    ],
  );

  final pending = Completer<Result<Ticket>>();
  blocTest<RegistrationCubit, RegistrationState>(
    'double tap: ONE request',
    setUp: () =>
        when(() => repository.register('e1')).thenAnswer((_) => pending.future),
    build: build,
    act: (cubit) async {
      unawaited(cubit.register('e1'));
      unawaited(cubit.register('e1'));
      pending.complete(Ok(confirmed));
      await Future<void>.delayed(Duration.zero);
    },
    expect: () => [const RegistrationSubmitting(), RegistrationDone(confirmed)],
    verify: (_) => verify(() => repository.register('e1')).called(1),
  );

  group('checkExisting: "already registered" when the page opens', () {
    blocTest<RegistrationCubit, RegistrationState>(
      'my ticket is found: shown instead of the button',
      setUp: () => when(
        () => repository.findMyTicketForEvent('e1'),
      ).thenAnswer((_) async => Ok(confirmed)),
      build: build,
      act: (cubit) => cubit.checkExisting('e1'),
      expect: () => [RegistrationDone(confirmed)],
    );

    blocTest<RegistrationCubit, RegistrationState>(
      'a waiting list ticket is shown too (with its position)',
      setUp: () => when(
        () => repository.findMyTicketForEvent('e1'),
      ).thenAnswer((_) async => Ok(waitlisted)),
      build: build,
      act: (cubit) => cubit.checkExisting('e1'),
      expect: () => [RegistrationDone(waitlisted)],
    );

    blocTest<RegistrationCubit, RegistrationState>(
      'a cancelled ticket: the Register button stays',
      setUp: () => when(
        () => repository.findMyTicketForEvent('e1'),
      ).thenAnswer((_) async => Ok(testTicket('c', status: 'cancelled'))),
      build: build,
      act: (cubit) => cubit.checkExisting('e1'),
      expect: () => <RegistrationState>[],
    );

    blocTest<RegistrationCubit, RegistrationState>(
      'nothing found: the button stays (never "not registered")',
      setUp: () => when(
        () => repository.findMyTicketForEvent('e1'),
      ).thenAnswer((_) async => const Ok(null)),
      build: build,
      act: (cubit) => cubit.checkExisting('e1'),
      expect: () => <RegistrationState>[],
    );

    blocTest<RegistrationCubit, RegistrationState>(
      'offline: silent, the button stays',
      setUp: () => when(
        () => repository.findMyTicketForEvent('e1'),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      act: (cubit) => cubit.checkExisting('e1'),
      expect: () => <RegistrationState>[],
    );

    blocTest<RegistrationCubit, RegistrationState>(
      'the user tapped Register meanwhile: the check does not overwrite it',
      setUp: () {
        final lookup = Completer<Result<Ticket?>>();
        when(
          () => repository.findMyTicketForEvent('e1'),
        ).thenAnswer((_) => lookup.future);
        when(
          () => repository.register('e1'),
        ).thenAnswer((_) async => Ok(waitlisted));
        // The lookup answers only after the registration.
        Future<void>.delayed(
          const Duration(milliseconds: 10),
          () => lookup.complete(Ok(confirmed)),
        );
      },
      build: build,
      act: (cubit) async {
        unawaited(cubit.checkExisting('e1'));
        await cubit.register('e1');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      },
      expect: () => [
        const RegistrationSubmitting(),
        RegistrationDone(waitlisted),
      ],
    );
  });
}
