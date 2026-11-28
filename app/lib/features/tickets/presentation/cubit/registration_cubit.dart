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
  RegistrationCubit(this._registerForEvent) : super(const RegistrationIdle());

  final RegisterForEvent _registerForEvent;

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
