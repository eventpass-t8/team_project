import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../entities/ticket.dart';
import '../entities/ticket_qr.dart';
import '../repositories/tickets_repository.dart';

class RegisterForEvent {
  const RegisterForEvent(this._repository);

  final TicketsRepository _repository;

  Future<Result<Ticket>> call(String eventId) => _repository.register(eventId);
}

class GetMyTickets {
  const GetMyTickets(this._repository);

  final TicketsRepository _repository;

  Future<Result<Paginated<Ticket>>> call({required int page}) =>
      _repository.getMyTickets(page: page);
}

class FindMyTicketForEvent {
  const FindMyTicketForEvent(this._repository);

  final TicketsRepository _repository;

  Future<Result<Ticket?>> call(String eventId) =>
      _repository.findMyTicketForEvent(eventId);
}

class GetCachedMyTickets {
  const GetCachedMyTickets(this._repository);

  final TicketsRepository _repository;

  Future<CachedTickets?> call() => _repository.getCachedMyTickets();
}

class CancelTicket {
  const CancelTicket(this._repository);

  final TicketsRepository _repository;

  Future<Result<void>> call(String ticketId) =>
      _repository.cancelTicket(ticketId);
}

class GetTicketQr {
  const GetTicketQr(this._repository);

  final TicketsRepository _repository;

  Future<Result<TicketQr>> call(String ticketId) =>
      _repository.getTicketQr(ticketId);
}
