part of 'my_tickets_bloc.dart';

sealed class MyTicketsEvent extends Equatable {
  const MyTicketsEvent();

  @override
  List<Object?> get props => [];
}

final class MyTicketsStarted extends MyTicketsEvent {
  const MyTicketsStarted();
}

final class MyTicketsRefreshed extends MyTicketsEvent {
  const MyTicketsRefreshed();
}

final class MyTicketsNextPageRequested extends MyTicketsEvent {
  const MyTicketsNextPageRequested();
}

/// The user confirmed "Cancel my registration" for this ticket.
final class MyTicketCancelRequested extends MyTicketsEvent {
  const MyTicketCancelRequested(this.ticketId);

  final String ticketId;

  @override
  List<Object?> get props => [ticketId];
}
