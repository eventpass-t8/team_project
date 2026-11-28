import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/tickets_usecases.dart';

/// The "Register" button of an event. A Cubit: one action, and a second tap
/// while a request is running is ignored by the guard below (the Cubit
/// equivalent of a droppable transformer).
class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit(this._registerForEvent, this._findMyTicket)
    : super(const RegistrationIdle());

  final RegisterForEvent _registerForEvent;
  final FindMyTicketForEvent _findMyTicket;

  /// When the page opens: if I already hold a ticket for this event, show it
  /// ("You are registered" / waiting list) instead of the button. Silent on
  /// failure or when nothing is found: the button stays, and registering
  /// again is harmless (the API returns the existing ticket).
  Future<void> checkExisting(String eventId) async {
    final result = await _findMyTicket(eventId);
    // The user may have tapped "Register" meanwhile: never overwrite that.
    if (isClosed || state is! RegistrationIdle) return;
    if (result case Ok(value: final ticket?) when !ticket.isCancelled) {
      emit(RegistrationDone(ticket));
    }
  }

  Future<void> register(String eventId) async {
    if (state is RegistrationSubmitting) return; // double tap
    emit(const RegistrationSubmitting());
    final result = await _registerForEvent(eventId);
    emit(switch (result) {
      Ok(:final value) => RegistrationDone(value),
      Err(:final failure) => RegistrationFailed(failure),
    });
  }
}

sealed class RegistrationState extends Equatable {
  const RegistrationState();

  @override
  List<Object?> get props => [];
}

final class RegistrationIdle extends RegistrationState {
  const RegistrationIdle();
}

final class RegistrationSubmitting extends RegistrationState {
  const RegistrationSubmitting();
}

/// The server's answer: the ticket is `confirmed` or `waitlisted`.
final class RegistrationDone extends RegistrationState {
  const RegistrationDone(this.ticket);

  final Ticket ticket;

  @override
  List<Object?> get props => [ticket];
}

/// e.g. 409 "registration closed", or no network. The user can try again.
final class RegistrationFailed extends RegistrationState {
  const RegistrationFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
