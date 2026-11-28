import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../entities/ticket.dart';
import '../entities/ticket_qr.dart';

/// "My tickets" as saved on the phone, and when it was saved.
typedef CachedTickets = ({List<Ticket> tickets, DateTime savedAt});

abstract interface class TicketsRepository {
  /// Registers the signed-in user. The server decides: `confirmed` if a
  /// place is free, otherwise `waitlisted`. Registering again returns the
  /// existing ticket (the API is idempotent).
  Future<Result<Ticket>> register(String eventId);

  /// My tickets, newest first, with their event when it can be loaded.
  /// The first page is also saved on the phone for the signed-in user.
  Future<Result<Paginated<Ticket>>> getMyTickets({required int page});

  /// The first page saved by [getMyTickets] for the signed-in user, or
  /// `null`. Never fails: a missing copy is not an error.
  Future<CachedTickets?> getCachedMyTickets();

  /// Cancels my ticket; a confirmed place goes to the first waitlisted.
  Future<Result<void>> cancelTicket(String ticketId);

  /// The QR code of my confirmed ticket. Without network, the last code
  /// received for this ticket is returned (marked as a saved copy).
  Future<Result<TicketQr>> getTicketQr(String ticketId);
}
