import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket_qr.dart';
import 'package:eventpass/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:eventpass/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:eventpass/features/tickets/presentation/cubit/ticket_qr_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTicketsRepository extends Mock implements TicketsRepository {}

void main() {
  late MockTicketsRepository repository;

  setUp(() => repository = MockTicketsRepository());

  TicketQrCubit build() => TicketQrCubit(GetTicketQr(repository));

  blocTest<TicketQrCubit, TicketQrState>(
    'success: the code is shown',
    setUp: () => when(
      () => repository.getTicketQr('t1'),
    ).thenAnswer((_) async => const Ok(TicketQr(token: 'jwt-1'))),
    build: build,
    act: (cubit) => cubit.load('t1'),
    expect: () => [
      const TicketQrLoading(),
      const TicketQrLoaded(TicketQr(token: 'jwt-1')),
    ],
  );

  blocTest<TicketQrCubit, TicketQrState>(
    'offline without a saved code: failure, which can be retried',
    setUp: () => when(
      () => repository.getTicketQr('t1'),
    ).thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    act: (cubit) => cubit.load('t1'),
    expect: () => [
      const TicketQrLoading(),
      const TicketQrFailure(NetworkFailure()),
    ],
    verify: (cubit) =>
        expect((cubit.state as TicketQrFailure).isNotConfirmed, isFalse),
  );

  blocTest<TicketQrCubit, TicketQrState>(
    'a waitlisted ticket: "not confirmed" failure (no retry offered)',
    setUp: () => when(() => repository.getTicketQr('t1')).thenAnswer(
      (_) async => const Err(
        ApiFailure(
          'This ticket is not confirmed.',
          code: ApiErrorCodes.ticketNotConfirmed,
        ),
      ),
    ),
    build: build,
    act: (cubit) => cubit.load('t1'),
    skip: 1,
    verify: (cubit) =>
        expect((cubit.state as TicketQrFailure).isNotConfirmed, isTrue),
  );
}
