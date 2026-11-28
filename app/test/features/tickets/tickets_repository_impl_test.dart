import 'package:dio/dio.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/pagination/paginated.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/events/data/datasources/events_remote_data_source.dart';
import 'package:eventpass/features/events/data/models/campus_event_model.dart';
import 'package:eventpass/features/tickets/data/datasources/ticket_qr_local_data_source.dart';
import 'package:eventpass/features/tickets/data/datasources/tickets_local_data_source.dart';
import 'package:eventpass/features/tickets/data/datasources/tickets_remote_data_source.dart';
import 'package:eventpass/features/tickets/data/models/ticket_model.dart';
import 'package:eventpass/features/tickets/data/repositories/tickets_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket_qr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../events/events_fixtures.dart';
import 'tickets_fixtures.dart';

class MockTicketsRemote extends Mock implements TicketsRemoteDataSource {}

class MockEventsRemote extends Mock implements EventsRemoteDataSource {}

class MockQrCache extends Mock implements TicketQrLocalDataSource {}

class MockTicketsCache extends Mock implements TicketsLocalDataSource {}

DioException _dioError({int? status, String? code}) {
  final options = RequestOptions(path: '/tickets/t1/qr');
  return DioException(
    requestOptions: options,
    type: status == null
        ? DioExceptionType.connectionError
        : DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response(
            requestOptions: options,
            statusCode: status,
            data: {
              'error': {'code': code, 'message': 'Rejected'},
            },
          ),
  );
}

void main() {
  late MockTicketsRemote tickets;
  late MockEventsRemote events;
  late MockQrCache qrCache;
  late MockTicketsCache ticketsCache;
  late TicketsRepositoryImpl repository;
  String? userId;
  final now = DateTime.utc(2026, 12, 1, 18);

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(<TicketModel>[]);
  });

  setUp(() {
    tickets = MockTicketsRemote();
    events = MockEventsRemote();
    qrCache = MockQrCache();
    ticketsCache = MockTicketsCache();
    userId = 'user-1';
    when(() => qrCache.save(any(), any(), any())).thenAnswer((_) async {});
    when(() => qrCache.delete(any())).thenAnswer((_) async {});
    when(() => ticketsCache.save(any(), any(), any())).thenAnswer((_) async {});
    repository = TicketsRepositoryImpl(
      tickets: tickets,
      events: events,
      qrCache: qrCache,
      ticketsCache: ticketsCache,
      currentUserId: () => userId,
      now: () => now,
    );
  });

  test(
    'each distinct event is loaded ONCE and attached to its tickets',
    () async {
      when(() => tickets.fetchMyTickets(page: 1)).thenAnswer(
        (_) async => Paginated(
          items: [
            TicketModel.fromJson(ticketJson('t1', eventId: 'e1')),
            TicketModel.fromJson(ticketJson('t2', eventId: 'e2')),
            TicketModel.fromJson(ticketJson('t3', eventId: 'e1')),
          ],
          page: 1,
          totalPages: 1,
          total: 3,
        ),
      );
      when(() => events.fetchEvent(any())).thenAnswer(
        (i) async => CampusEventModel.fromJson(
          eventJson(i.positionalArguments.first as String),
        ),
      );

      final result = await repository.getMyTickets(page: 1);

      final list = (result as Ok<Paginated<Ticket>>).value.items;
      expect(list.map((t) => t.event?.id), ['e1', 'e2', 'e1']);
      verify(() => events.fetchEvent('e1')).called(1);
      verify(() => events.fetchEvent('e2')).called(1);
    },
  );

  test('an event that fails to load does not fail the page', () async {
    when(() => tickets.fetchMyTickets(page: 1)).thenAnswer(
      (_) async => Paginated(
        items: [TicketModel.fromJson(ticketJson('t1', eventId: 'gone'))],
        page: 1,
        totalPages: 1,
        total: 1,
      ),
    );
    when(() => events.fetchEvent('gone')).thenThrow(Exception('404'));

    final result = await repository.getMyTickets(page: 1);

    final ticket = (result as Ok<Paginated<Ticket>>).value.items.single;
    expect(ticket.id, 't1');
    expect(ticket.event, isNull);
  });

  test('an event already embedded by the API is not fetched again', () async {
    final json = ticketJson('t1', eventId: 'e1')..['event'] = eventJson('e1');
    when(() => tickets.fetchMyTickets(page: 1)).thenAnswer(
      (_) async => Paginated(
        items: [TicketModel.fromJson(json)],
        page: 1,
        totalPages: 1,
        total: 1,
      ),
    );

    final result = await repository.getMyTickets(page: 1);

    expect(
      (result as Ok<Paginated<Ticket>>).value.items.single.event?.id,
      'e1',
    );
    verifyNever(() => events.fetchEvent(any()));
  });

  test(
    'a 409 on cancel becomes a ServerFailure with the API message',
    () async {
      final options = RequestOptions(path: '/tickets/t1');
      when(() => tickets.cancel('t1')).thenThrow(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 409,
            data: {
              'error': {
                'code': 'TICKET_ALREADY_USED',
                'message': 'This ticket was already used',
              },
            },
          ),
        ),
      );

      final result = await repository.cancelTicket('t1');

      expect(
        (result as Err).failure,
        const ServerFailure('This ticket was already used'),
      );
    },
  );

  group('QR code (network first, saved copy only offline)', () {
    test('online: the code of the server is returned and saved', () async {
      when(() => tickets.fetchQrToken('t1')).thenAnswer((_) async => 'jwt-1');

      final result = await repository.getTicketQr('t1');

      expect((result as Ok<TicketQr>).value, const TicketQr(token: 'jwt-1'));
      verify(() => qrCache.save('t1', 'jwt-1', now)).called(1);
    });

    test('offline with a saved code: the saved copy is returned', () async {
      final savedAt = DateTime(2026, 11, 30, 9);
      when(() => tickets.fetchQrToken('t1')).thenThrow(_dioError());
      when(
        () => qrCache.read('t1'),
      ).thenAnswer((_) async => (token: 'jwt-old', savedAt: savedAt));

      final result = await repository.getTicketQr('t1');

      final qr = (result as Ok<TicketQr>).value;
      expect(qr, TicketQr(token: 'jwt-old', savedAt: savedAt));
      expect(qr.isSavedCopy, isTrue);
    });

    test('offline and nothing saved: NetworkFailure', () async {
      when(() => tickets.fetchQrToken('t1')).thenThrow(_dioError());
      when(() => qrCache.read('t1')).thenAnswer((_) async => null);

      final result = await repository.getTicketQr('t1');

      expect((result as Err).failure, isA<NetworkFailure>());
    });

    test('a corrupt saved code counts as nothing saved', () async {
      when(() => tickets.fetchQrToken('t1')).thenThrow(_dioError());
      when(() => qrCache.read('t1')).thenThrow(const FormatException());

      final result = await repository.getTicketQr('t1');

      expect((result as Err).failure, isA<NetworkFailure>());
    });

    test(
      '409 TICKET_NOT_CONFIRMED wins over the saved copy and deletes it',
      () async {
        when(() => tickets.fetchQrToken('t1')).thenThrow(
          _dioError(status: 409, code: ApiErrorCodes.ticketNotConfirmed),
        );

        final result = await repository.getTicketQr('t1');

        final failure = (result as Err).failure as ApiFailure;
        expect(failure.code, ApiErrorCodes.ticketNotConfirmed);
        verify(() => qrCache.delete('t1')).called(1);
        verifyNever(() => qrCache.read(any()));
      },
    );

    test(
      'a saved code that cannot be written does not fail the call',
      () async {
        when(() => tickets.fetchQrToken('t1')).thenAnswer((_) async => 'jwt-1');
        when(
          () => qrCache.save(any(), any(), any()),
        ).thenThrow(Exception('storage locked'));

        final result = await repository.getTicketQr('t1');

        expect(result, isA<Ok<TicketQr>>());
      },
    );

    test('cancelling a ticket forgets its saved QR code', () async {
      when(() => tickets.cancel('t1')).thenAnswer((_) async {});

      final result = await repository.cancelTicket('t1');

      expect(result, isA<Ok<void>>());
      verify(() => qrCache.delete('t1')).called(1);
    });
  });

  group('My tickets saved on the phone, per user', () {
    Paginated<TicketModel> onePage(int page) => Paginated(
      items: [TicketModel.fromJson(ticketJson('t1', eventId: 'e1'))],
      page: page,
      totalPages: 2,
      total: 2,
    );

    setUp(() {
      when(() => events.fetchEvent(any())).thenAnswer(
        (i) async => CampusEventModel.fromJson(
          eventJson(i.positionalArguments.first as String),
        ),
      );
    });

    test('page 1 is saved for the signed-in user, with its events', () async {
      when(
        () => tickets.fetchMyTickets(page: 1),
      ).thenAnswer((_) async => onePage(1));

      await repository.getMyTickets(page: 1);

      final saved =
          verify(
                () => ticketsCache.save('user-1', captureAny(), now),
              ).captured.single
              as List<TicketModel>;
      expect(saved.single.event?.id, 'e1');
    });

    test('other pages are not saved', () async {
      when(
        () => tickets.fetchMyTickets(page: 2),
      ).thenAnswer((_) async => onePage(2));

      await repository.getMyTickets(page: 2);

      verifyNever(() => ticketsCache.save(any(), any(), any()));
    });

    test('nobody signed in: nothing saved, nothing read', () async {
      userId = null;
      when(
        () => tickets.fetchMyTickets(page: 1),
      ).thenAnswer((_) async => onePage(1));

      await repository.getMyTickets(page: 1);

      verifyNever(() => ticketsCache.save(any(), any(), any()));
      expect(await repository.getCachedMyTickets(), isNull);
      verifyNever(() => ticketsCache.read(any()));
    });

    test('the saved copy of THIS user is returned', () async {
      final savedAt = DateTime(2026, 11, 30);
      when(() => ticketsCache.read('user-1')).thenAnswer(
        (_) async => (
          tickets: [TicketModel.fromJson(ticketJson('t1'))],
          savedAt: savedAt,
        ),
      );

      final cached = await repository.getCachedMyTickets();

      expect(cached?.tickets.single.id, 't1');
      expect(cached?.savedAt, savedAt);
    });

    test('an unreadable copy counts as nothing saved', () async {
      when(
        () => ticketsCache.read('user-1'),
      ).thenThrow(const FormatException());

      expect(await repository.getCachedMyTickets(), isNull);
    });

    test('a copy that cannot be written does not fail the list', () async {
      when(
        () => tickets.fetchMyTickets(page: 1),
      ).thenAnswer((_) async => onePage(1));
      when(
        () => ticketsCache.save(any(), any(), any()),
      ).thenThrow(Exception('storage locked'));

      expect(await repository.getMyTickets(page: 1), isA<Ok<dynamic>>());
    });
  });

  test('an incomplete embedded event is replaced by the real one', () async {
    final json = ticketJson('t1', eventId: 'e1')..['event'] = {'title': 'Jazz'};
    when(() => tickets.fetchMyTickets(page: 1)).thenAnswer(
      (_) async => Paginated(
        items: [TicketModel.fromJson(json)],
        page: 1,
        totalPages: 1,
        total: 1,
      ),
    );
    when(
      () => events.fetchEvent('e1'),
    ).thenAnswer((_) async => CampusEventModel.fromJson(eventJson('e1')));

    final result = await repository.getMyTickets(page: 1);

    expect(
      (result as Ok<Paginated<Ticket>>).value.items.single.event?.id,
      'e1',
    );
  });

  group('findMyTicketForEvent ("already registered")', () {
    Paginated<TicketModel> pageWith(List<String> eventIds) => Paginated(
      items: [
        for (final (i, id) in eventIds.indexed)
          TicketModel.fromJson(ticketJson('t$i', eventId: id)),
      ],
      page: 1,
      totalPages: 3,
      total: 45,
    );

    test('the event id is sent as a hint and checked by the app', () async {
      when(
        () => tickets.fetchMyTickets(page: 1, eventId: 'e2'),
      ).thenAnswer((_) async => pageWith(['e2']));

      final result = await repository.findMyTicketForEvent('e2');

      expect((result as Ok<Ticket?>).value?.eventId, 'e2');
    });

    test('a server that IGNORES the filter: the right ticket is picked', () {
      when(
        () => tickets.fetchMyTickets(page: 1, eventId: 'e2'),
      ).thenAnswer((_) async => pageWith(['e1', 'e2', 'e3']));

      expect(
        repository
            .findMyTicketForEvent('e2')
            .then((r) => (r as Ok<Ticket?>).value?.id),
        completion('t1'),
      );
    });

    test('a server that ignores the filter and has no match: null, '
        'never a wrong ticket', () async {
      when(
        () => tickets.fetchMyTickets(page: 1, eventId: 'e9'),
      ).thenAnswer((_) async => pageWith(['e1', 'e2']));

      final result = await repository.findMyTicketForEvent('e9');

      expect((result as Ok<Ticket?>).value, isNull);
    });
  });
}
