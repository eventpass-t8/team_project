import 'package:dio/dio.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/network/auth_interceptor.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:eventpass/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:eventpass/features/clubs/data/datasources/clubs_remote_data_source.dart';
import 'package:eventpass/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:eventpass/features/events/data/datasources/events_remote_data_source.dart';
import 'package:eventpass/features/events/domain/entities/event_draft.dart';
import 'package:eventpass/features/tickets/data/datasources/ticket_qr_local_data_source.dart';
import 'package:eventpass/features/tickets/data/datasources/tickets_local_data_source.dart';
import 'package:eventpass/features/tickets/data/models/ticket_model.dart';
import 'package:eventpass/features/tickets/data/datasources/tickets_remote_data_source.dart';
import 'package:eventpass/features/tickets/data/repositories/tickets_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket.dart';
import 'package:eventpass/features/tickets/domain/entities/ticket_qr.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_token_storage.dart';

// App <-> API CONTRACT TEST of the Member 3 screens: the real data layer of
// the app (clubs, events CRUD, registration, my tickets, QR code,
// cancellation, dashboard) against a REAL running API, through one realistic scenario.
//
// It needs an organizer account (club organizers are created by an admin),
// so it runs only when one is given, e.g. with the local demo data:
//   flutter test test/integration/member3_flows_api_contract_test.dart \
//     --dart-define=INTEGRATION_API_URL=http://127.0.0.1:3100/api/v1 \
//     --dart-define=INTEGRATION_ORGANIZER_EMAIL=organizer@eventpass.test \
//     --dart-define=INTEGRATION_PASSWORD=demo-password-1
// It creates one event (cancelled at the end) and two users.
const apiUrl = String.fromEnvironment('INTEGRATION_API_URL');
const organizerEmail = String.fromEnvironment('INTEGRATION_ORGANIZER_EMAIL');
const password = String.fromEnvironment('INTEGRATION_PASSWORD');

/// The QR cache of the app without the phone's secure storage.
class _MemoryQrCache implements TicketQrLocalDataSource {
  final _codes = <String, ({String token, DateTime savedAt})>{};

  @override
  Future<void> save(String ticketId, String token, DateTime savedAt) async =>
      _codes[ticketId] = (token: token, savedAt: savedAt);

  @override
  Future<({String token, DateTime savedAt})?> read(String ticketId) async =>
      _codes[ticketId];

  @override
  Future<void> delete(String ticketId) async => _codes.remove(ticketId);
}

/// The saved copy of "My tickets" without the phone's secure storage.
class _MemoryTicketsCache implements TicketsLocalDataSource {
  final _copies = <String, ({List<TicketModel> tickets, DateTime savedAt})>{};

  @override
  Future<void> save(
    String userId,
    List<TicketModel> tickets,
    DateTime savedAt,
  ) async => _copies[userId] = (tickets: tickets, savedAt: savedAt);

  @override
  Future<({List<TicketModel> tickets, DateTime savedAt})?> read(
    String userId,
  ) async => _copies[userId];
}

/// A signed-in user: its own Dio (Bearer + refresh) and token storage.
class _User {
  _User._(this.dio);

  final Dio dio;

  static Future<_User> signIn({String? email, bool register = false}) async {
    final storage = MemoryTokenStorage();
    Dio make() => Dio(BaseOptions(baseUrl: apiUrl));
    final dio = make()
      ..interceptors.add(
        AuthInterceptor(
          tokenStorage: storage,
          plainDio: make(),
          onSessionExpired: () {},
        ),
      );
    final auth = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(dio),
      tokenStorage: storage,
    );
    final result = register
        ? await auth.register(
            name: 'Contract User',
            email: 'm3-${DateTime.now().microsecondsSinceEpoch}@example.com',
            password: 'correct-horse-9',
          )
        : await auth.login(email: email!, password: password);
    expect(result, isA<Ok<dynamic>>(), reason: 'sign in ${email ?? 'new'}');
    return _User._(dio);
  }
}

void main() {
  final skip = apiUrl.isEmpty || organizerEmail.isEmpty || password.isEmpty
      ? 'set INTEGRATION_API_URL, INTEGRATION_ORGANIZER_EMAIL and '
            'INTEGRATION_PASSWORD to run'
      : false;

  test('organizer + two attendees: the full Member 3 flow', () async {
    final organizer = await _User.signIn(email: organizerEmail);
    final first = await _User.signIn(register: true);
    final second = await _User.signIn(register: true);

    // My clubs: the organizer role comes from the server (myRole).
    final clubs = await ClubsRemoteDataSource(
      organizer.dio,
    ).fetchMyClubs(page: 1);
    final club = clubs.items.firstWhere((c) => c.isOrganizer);
    expect(
      (await ClubsRemoteDataSource(first.dio).fetchClub(club.id)).myRole,
      isNull,
    );

    // Create an event with ONE place.
    final organizerEvents = EventsRemoteDataSource(organizer.dio);
    final start = DateTime.now().add(const Duration(days: 3));
    final created = await organizerEvents.createEvent(
      club.id,
      EventDraft(
        title: 'Contract test night',
        description: 'Dress code: none',
        location: 'Room 1',
        startsAt: start,
        endsAt: start.add(const Duration(hours: 2)),
        capacity: 1,
      ),
    );
    expect(created.clubId, club.id);
    expect(created.seatsLeft, 1);

    // A student may not create an event in that club: 403 from the API.
    await expectLater(
      EventsRemoteDataSource(first.dio).createEvent(
        club.id,
        EventDraft(
          title: 'Not allowed',
          description: '',
          location: 'Room 2',
          startsAt: start,
          endsAt: start.add(const Duration(hours: 1)),
          capacity: null,
        ),
      ),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          403,
        ),
      ),
    );

    // Registration: first confirmed, second on the waiting list.
    final firstTickets = TicketsRepositoryImpl(
      tickets: TicketsRemoteDataSource(first.dio),
      events: EventsRemoteDataSource(first.dio),
      qrCache: _MemoryQrCache(),
      ticketsCache: _MemoryTicketsCache(),
      currentUserId: () => 'first',
    );
    final secondTickets = TicketsRepositoryImpl(
      tickets: TicketsRemoteDataSource(second.dio),
      events: EventsRemoteDataSource(second.dio),
      qrCache: _MemoryQrCache(),
      ticketsCache: _MemoryTicketsCache(),
      currentUserId: () => 'second',
    );
    final mine = (await firstTickets.register(created.id) as Ok<Ticket>).value;
    final theirs =
        (await secondTickets.register(created.id) as Ok<Ticket>).value;
    expect(mine.isConfirmed, isTrue);
    expect(theirs.isWaitlisted, isTrue);
    expect(theirs.waitlistPosition, 1);

    // My tickets: the event is attached for display.
    final list = (await firstTickets.getMyTickets(page: 1) as Ok).value;
    final listed = (list.items as List<Ticket>).firstWhere(
      (t) => t.id == mine.id,
    );
    expect(listed.event?.title, 'Contract test night');
    // ...and saved on the phone with its event, for the door (offline).
    final saved = await firstTickets.getCachedMyTickets();
    expect(
      saved?.tickets.firstWhere((t) => t.id == mine.id).event?.title,
      'Contract test night',
    );

    // "Already registered": found by the app whatever the server does with
    // the eventId hint (today it ignores it); the checked id decides.
    final found =
        (await firstTickets.findMyTicketForEvent(created.id) as Ok<Ticket?>)
            .value;
    expect(found?.id, mine.id);

    // QR code (Member 4's endpoint): only for the confirmed ticket.
    final qr = (await firstTickets.getTicketQr(mine.id) as Ok<TicketQr>).value;
    expect(qr.token.split('.'), hasLength(3), reason: 'a signed JWT');
    expect(qr.isSavedCopy, isFalse);
    final waitlistedQr = await secondTickets.getTicketQr(theirs.id);
    expect(
      ((waitlistedQr as Err).failure as ApiFailure).code,
      ApiErrorCodes.ticketNotConfirmed,
    );

    // Dashboard (organizer only).
    final dashboards = DashboardRemoteDataSource(organizer.dio);
    var figures = await dashboards.fetch(created.id);
    expect(figures.confirmed, 1);
    expect(figures.waitlisted, 1);
    expect(figures.registrationsPerDay.single.count, 2);
    await expectLater(
      DashboardRemoteDataSource(first.dio).fetch(created.id),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          403,
        ),
      ),
    );

    // Cancel: the second attendee is promoted.
    expect(await firstTickets.cancelTicket(mine.id), isA<Ok<void>>());
    figures = await dashboards.fetch(created.id);
    expect(figures.confirmed, 1);
    expect(figures.waitlisted, 0);
    expect(figures.cancelled, 1);

    // Edit, then cancel the event.
    final edited = await organizerEvents.updateEvent(
      created.id,
      EventDraft(
        title: 'Contract test night (edited)',
        description: 'Dress code: none',
        location: 'Room 1',
        startsAt: start,
        endsAt: start.add(const Duration(hours: 3)),
        capacity: 1,
      ),
    );
    expect(edited.title, 'Contract test night (edited)');
    await organizerEvents.cancelEvent(created.id);
    expect((await organizerEvents.fetchEvent(created.id)).isCancelled, isTrue);
  }, skip: skip);
}
