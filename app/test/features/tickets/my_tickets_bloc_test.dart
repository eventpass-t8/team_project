import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/pagination/paginated.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket.dart';
import 'package:eventpass/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:eventpass/features/tickets/domain/usecases/tickets_usecases.dart';
import 'package:eventpass/features/tickets/presentation/bloc/my_tickets_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'tickets_fixtures.dart';

class MockTicketsRepository extends Mock implements TicketsRepository {}

void main() {
  late MockTicketsRepository repository;
  final now = DateTime(2026, 11, 26, 12);
  final a = testTicket('a');
  final b = testTicket('b', status: 'waitlisted', waitlistPosition: 1);
  final used = testTicket('u', checkedInAt: DateTime(2026, 11, 25));
  const offline = NetworkFailure();
  const alreadyUsed = ServerFailure('This ticket was already used');

  MyTicketsBloc buildBloc() => MyTicketsBloc(
    getMyTickets: GetMyTickets(repository),
    getCachedMyTickets: GetCachedMyTickets(repository),
    cancelTicket: CancelTicket(repository),
    now: () => now,
  );

  Paginated<Ticket> pageOf(List<Ticket> items, {int page = 1, int total = 1}) =>
      Paginated(
        items: items,
        page: page,
        totalPages: total,
        total: items.length,
      );

  final loaded = MyTicketsState(
    status: MyTicketsStatus.success,
    tickets: [a, b],
    page: 1,
  );

  setUp(() {
    repository = MockTicketsRepository();
    // Nothing saved on the phone unless a test says otherwise.
    when(() => repository.getCachedMyTickets()).thenAnswer((_) async => null);
  });

  group('loading', () {
    blocTest<MyTicketsBloc, MyTicketsState>(
      'success: the first page',
      setUp: () => when(
        () => repository.getMyTickets(page: 1),
      ).thenAnswer((_) async => Ok(pageOf([a, b], total: 2))),
      build: buildBloc,
      act: (bloc) => bloc.add(const MyTicketsStarted()),
      expect: () => [
        const MyTicketsState(),
        MyTicketsState(
          status: MyTicketsStatus.success,
          tickets: [a, b],
          page: 1,
          hasMore: true,
        ),
      ],
    );

    blocTest<MyTicketsBloc, MyTicketsState>(
      'failure with nothing shown: the error state',
      setUp: () => when(
        () => repository.getMyTickets(page: 1),
      ).thenAnswer((_) async => const Err(offline)),
      build: buildBloc,
      act: (bloc) => bloc.add(const MyTicketsStarted()),
      expect: () => [
        const MyTicketsState(),
        const MyTicketsState(status: MyTicketsStatus.failure, failure: offline),
      ],
    );

    blocTest<MyTicketsBloc, MyTicketsState>(
      'a failed refresh keeps the tickets on screen',
      setUp: () => when(
        () => repository.getMyTickets(page: 1),
      ).thenAnswer((_) async => const Err(offline)),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const MyTicketsRefreshed()),
      expect: () => [
        loaded.copyWith(status: MyTicketsStatus.loading),
        loaded.copyWith(failure: offline),
      ],
    );

    blocTest<MyTicketsBloc, MyTicketsState>(
      'next page is appended',
      setUp: () => when(
        () => repository.getMyTickets(page: 2),
      ).thenAnswer((_) async => Ok(pageOf([used], page: 2, total: 2))),
      build: buildBloc,
      seed: () => loaded.copyWith(hasMore: true),
      act: (bloc) => bloc.add(const MyTicketsNextPageRequested()),
      expect: () => [
        loaded.copyWith(hasMore: true, isLoadingMore: true),
        loaded.copyWith(tickets: [a, b, used], page: 2, hasMore: false),
      ],
    );
  });

  group('cancel: optimistic update with rollback (F8)', () {
    blocTest<MyTicketsBloc, MyTicketsState>(
      'success: shown as cancelled AT ONCE, then confirmed by the server',
      setUp: () => when(
        () => repository.cancelTicket('a'),
      ).thenAnswer((_) async => const Ok(null)),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const MyTicketCancelRequested('a')),
      expect: () => [
        // 1. before any answer: cancelled on screen, marked pending
        loaded.copyWith(
          tickets: [a.asCancelled(now), b],
          pendingCancelIds: {'a'},
        ),
        // 2. server said yes: nothing to undo
        loaded.copyWith(tickets: [a.asCancelled(now), b], pendingCancelIds: {}),
      ],
    );

    blocTest<MyTicketsBloc, MyTicketsState>(
      'failure: ROLLBACK, the ticket comes back exactly as it was + reason',
      setUp: () => when(
        () => repository.cancelTicket('a'),
      ).thenAnswer((_) async => const Err(alreadyUsed)),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) => bloc.add(const MyTicketCancelRequested('a')),
      expect: () => [
        loaded.copyWith(
          tickets: [a.asCancelled(now), b],
          pendingCancelIds: {'a'},
        ),
        loaded.copyWith(pendingCancelIds: {}, cancelFailure: alreadyUsed),
      ],
      verify: (bloc) => expect(bloc.state.tickets.first, a),
    );

    final pending = Completer<Result<void>>();
    blocTest<MyTicketsBloc, MyTicketsState>(
      'a second tap on the same ticket while cancelling sends nothing',
      setUp: () => when(
        () => repository.cancelTicket('a'),
      ).thenAnswer((_) => pending.future),
      build: buildBloc,
      seed: () => loaded,
      act: (bloc) async {
        bloc
          ..add(const MyTicketCancelRequested('a'))
          ..add(const MyTicketCancelRequested('a'));
        await Future<void>.delayed(Duration.zero);
        pending.complete(const Ok(null));
      },
      skip: 2, // the two states are checked by the success test above
      expect: () => <MyTicketsState>[],
      verify: (_) => verify(() => repository.cancelTicket('a')).called(1),
    );

    blocTest<MyTicketsBloc, MyTicketsState>(
      'a checked-in ticket cannot be cancelled (same rule as the API)',
      build: buildBloc,
      seed: () => loaded.copyWith(tickets: [used]),
      act: (bloc) => bloc.add(const MyTicketCancelRequested('u')),
      expect: () => <MyTicketsState>[],
      verify: (_) => verifyNever(() => repository.cancelTicket(any())),
    );
  });

  group(
    'offline: the copy saved on the phone (tickets usable at the door)',
    () {
      final savedAt = DateTime(2026, 11, 25, 18, 30);

      blocTest<MyTicketsBloc, MyTicketsState>(
        'network down + saved copy: the saved tickets, with their date',
        setUp: () {
          when(
            () => repository.getMyTickets(page: 1),
          ).thenAnswer((_) async => const Err(offline));
          when(
            () => repository.getCachedMyTickets(),
          ).thenAnswer((_) async => (tickets: [a, b], savedAt: savedAt));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const MyTicketsStarted()),
        expect: () => [
          const MyTicketsState(),
          MyTicketsState(
            status: MyTicketsStatus.success,
            tickets: [a, b],
            page: 1,
            cachedAt: savedAt,
            failure: offline,
          ),
        ],
      );

      blocTest<MyTicketsBloc, MyTicketsState>(
        'a server error is NOT hidden behind the saved copy',
        setUp: () => when(
          () => repository.getMyTickets(page: 1),
        ).thenAnswer((_) async => const Err(alreadyUsed)),
        build: buildBloc,
        act: (bloc) => bloc.add(const MyTicketsStarted()),
        expect: () => [
          const MyTicketsState(),
          const MyTicketsState(
            status: MyTicketsStatus.failure,
            failure: alreadyUsed,
          ),
        ],
        verify: (_) => verifyNever(() => repository.getCachedMyTickets()),
      );

      blocTest<MyTicketsBloc, MyTicketsState>(
        'back online: the fresh list replaces the saved copy (banner gone)',
        setUp: () => when(
          () => repository.getMyTickets(page: 1),
        ).thenAnswer((_) async => Ok(pageOf([a]))),
        build: buildBloc,
        seed: () => MyTicketsState(
          status: MyTicketsStatus.success,
          tickets: [a, b],
          page: 1,
          cachedAt: savedAt,
          failure: offline,
        ),
        act: (bloc) => bloc.add(const MyTicketsRefreshed()),
        skip: 1,
        expect: () => [
          MyTicketsState(
            status: MyTicketsStatus.success,
            tickets: [a],
            page: 1,
          ),
        ],
      );
    },
  );
}
