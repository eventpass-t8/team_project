import '../../../../core/error/failure.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../../../events/data/datasources/events_remote_data_source.dart';
import '../../../events/domain/entities/campus_event.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/entities/ticket_qr.dart';
import '../../domain/repositories/tickets_repository.dart';
import '../datasources/ticket_qr_local_data_source.dart';
import '../datasources/tickets_local_data_source.dart';
import '../datasources/tickets_remote_data_source.dart';
import '../models/ticket_model.dart';

/// Tickets + their events. The ticket DTO of the API has only `eventId`, so
/// the events of a page are loaded here, ONCE per distinct event and in
/// parallel (at most 20 small requests per page). When the API embeds the
/// event in the ticket, those calls disappear on their own.
class TicketsRepositoryImpl implements TicketsRepository {
  TicketsRepositoryImpl({
    required this._tickets,
    required this._events,
    required this._qrCache,
    required this._ticketsCache,
    required this._currentUserId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final TicketsRemoteDataSource _tickets;
  final EventsRemoteDataSource _events;
  final TicketQrLocalDataSource _qrCache;
  final TicketsLocalDataSource _ticketsCache;

  /// Id of the signed-in user (`null` if nobody): the saved copy of "My
  /// tickets" belongs to one user. Given by the composition root.
  final String? Function() _currentUserId;
  final DateTime Function() _now;

  @override
  Future<Result<Ticket>> register(String eventId) =>
      guard<Ticket>(() => _tickets.register(eventId));

  @override
  Future<Result<Paginated<Ticket>>> getMyTickets({required int page}) {
    return guard<Paginated<Ticket>>(() async {
      final result = await _tickets.fetchMyTickets(page: page);
      final missing = {
        for (final t in result.items)
          if (t.event == null) t.eventId,
      };
      final events = await _loadEvents(missing);
      final items = [
        for (final t in result.items)
          t.event == null ? t.withEvent(events[t.eventId]) : t,
      ];
      if (page == 1) await _saveTickets(items);
      return Paginated<Ticket>(
        items: items,
        page: result.page,
        totalPages: result.totalPages,
        total: result.total,
      );
    });
  }

  @override
  Future<Result<Ticket?>> findMyTicketForEvent(String eventId) {
    return guard<Ticket?>(() async {
      final result = await _tickets.fetchMyTickets(page: 1, eventId: eventId);
      // Checked HERE: a server that ignores the filter returns all my
      // tickets, so the event id of each ticket is what decides.
      return result.items.where((t) => t.eventId == eventId).firstOrNull;
    });
  }

  @override
  Future<CachedTickets?> getCachedMyTickets() async {
    final userId = _currentUserId();
    if (userId == null) return null;
    try {
      final saved = await _ticketsCache.read(userId);
      if (saved == null) return null;
      return (tickets: saved.tickets, savedAt: saved.savedAt);
    } catch (_) {
      return null; // unreadable copy: as if nothing was saved
    }
  }

  /// Best effort, like every cache: never turns a success into an error.
  Future<void> _saveTickets(List<TicketModel> tickets) async {
    final userId = _currentUserId();
    if (userId == null) return;
    try {
      await _ticketsCache.save(userId, tickets, _now());
    } catch (_) {}
  }

  @override
  Future<Result<void>> cancelTicket(String ticketId) async {
    final result = await guard<void>(() => _tickets.cancel(ticketId));
    // A cancelled ticket no longer gives entry: forget its saved QR code.
    if (result is Ok<void>) await _forgetQr(ticketId);
    return result;
  }

  /// Network first: the server says whether the ticket is (still) confirmed.
  /// The saved copy is used ONLY when the server cannot be reached; any
  /// answer of the server (e.g. 409 TICKET_NOT_CONFIRMED) wins over it.
  @override
  Future<Result<TicketQr>> getTicketQr(String ticketId) async {
    final result = await guard<String>(() => _tickets.fetchQrToken(ticketId));
    switch (result) {
      case Ok(value: final token):
        await _saveQr(ticketId, token);
        return Ok(TicketQr(token: token));
      case Err(failure: NetworkFailure()):
        final saved = await _readQr(ticketId);
        return saved == null
            ? Err(result.failure)
            : Ok(TicketQr(token: saved.token, savedAt: saved.savedAt));
      case Err(:final failure):
        if (failure is ApiFailure &&
            failure.code == ApiErrorCodes.ticketNotConfirmed) {
          await _forgetQr(ticketId);
        }
        return Err(failure);
    }
  }

  // The QR cache is best effort: a phone that cannot write or read it must
  // not turn a success into an error.
  Future<void> _saveQr(String ticketId, String token) async {
    try {
      await _qrCache.save(ticketId, token, _now());
    } catch (_) {}
  }

  Future<({String token, DateTime savedAt})?> _readQr(String ticketId) async {
    try {
      return await _qrCache.read(ticketId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _forgetQr(String ticketId) async {
    try {
      await _qrCache.delete(ticketId);
    } catch (_) {}
  }

  /// Event id -> event. An event that fails to load is simply missing: the
  /// ticket is still listed (with less detail) instead of failing the page.
  Future<Map<String, CampusEvent>> _loadEvents(Set<String> ids) async {
    final loaded = await Future.wait(
      ids.map((id) async {
        try {
          return await _events.fetchEvent(id);
        } catch (_) {
          return null;
        }
      }),
    );
    return {for (final event in loaded.nonNulls) event.id: event};
  }
}
