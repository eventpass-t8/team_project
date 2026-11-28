import '../../../../core/network/error_mapper.dart';
import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../../../events/data/datasources/events_remote_data_source.dart';
import '../../../events/domain/entities/campus_event.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/repositories/tickets_repository.dart';
import '../datasources/tickets_remote_data_source.dart';

/// Tickets + their events. The ticket DTO of the API has only `eventId`, so
/// the events of a page are loaded here, ONCE per distinct event and in
/// parallel (at most 20 small requests per page). When the API embeds the
/// event in the ticket, those calls disappear on their own.
class TicketsRepositoryImpl implements TicketsRepository {
  const TicketsRepositoryImpl({required this._tickets, required this._events});

  final TicketsRemoteDataSource _tickets;
  final EventsRemoteDataSource _events;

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
      return Paginated(
        items: [
          for (final t in result.items)
            t.event == null ? t.withEvent(events[t.eventId]) : t,
        ],
        page: result.page,
        totalPages: result.totalPages,
        total: result.total,
      );
    });
  }

  @override
  Future<Result<void>> cancelTicket(String ticketId) =>
      guard<void>(() => _tickets.cancel(ticketId));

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
