import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../entities/ticket.dart';

abstract interface class TicketsRepository {
  /// Registers the signed-in user. The server decides: `confirmed` if a
  /// place is free, otherwise `waitlisted`. Registering again returns the
  /// existing ticket (the API is idempotent).
  Future<Result<Ticket>> register(String eventId);

  /// My tickets, newest first, with their event when it can be loaded.
  Future<Result<Paginated<Ticket>>> getMyTickets({required int page});

  /// Cancels my ticket; a confirmed place goes to the first waitlisted.
  Future<Result<void>> cancelTicket(String ticketId);
}
