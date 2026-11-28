import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../clubs/domain/entities/club.dart';
import '../../../clubs/domain/usecases/clubs_usecases.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/usecases/events_usecases.dart';

/// The details of one event, and what I may do with it.
///
/// It loads the event, then its club (for the club name and MY role in it):
/// organizers of that club see "Edit", "Dashboard" and "Cancel event".
/// The role only changes what is SHOWN; the API checks it again (A7).
class EventDetailCubit extends Cubit<EventDetailState> {
  EventDetailCubit({
    required this._getEvent,
    required this._getClub,
    required this._cancelEvent,
  }) : super(const EventDetailLoading());

  final GetEvent _getEvent;
  final GetClub _getClub;
  final CancelEvent _cancelEvent;

  Future<void> load(String eventId) async {
    emit(const EventDetailLoading());
    final result = await _getEvent(eventId);
    switch (result) {
      case Ok(value: final event):
        // The club is extra information: if it fails, the event is still
        // shown (without the organizer actions).
        final club = switch (await _getClub(event.clubId)) {
          Ok(:final value) => value,
          Err() => null,
        };
        emit(EventDetailLoaded(event: event, club: club));
      case Err(:final failure):
        emit(EventDetailFailure(failure));
    }
  }

  /// Organizer action. The event stays on screen while the request runs.
  Future<void> cancelEvent() async {
    final current = state;
    if (current is! EventDetailLoaded || current.isCancelling) return;
    emit(current.copyWith(isCancelling: true, clearActionFailure: true));
    final result = await _cancelEvent(current.event.id);
    switch (result) {
      case Ok():
        await load(current.event.id); // shows the "Cancelled" status
      case Err(:final failure):
        emit(current.copyWith(isCancelling: false, actionFailure: failure));
    }
  }
}

sealed class EventDetailState extends Equatable {
  const EventDetailState();

  @override
  List<Object?> get props => [];
}

final class EventDetailLoading extends EventDetailState {
  const EventDetailLoading();
}

final class EventDetailLoaded extends EventDetailState {
  const EventDetailLoaded({
    required this.event,
    required this.club,
    this.isCancelling = false,
    this.actionFailure,
  });

  final CampusEvent event;

  /// `null` if the club could not be loaded.
  final Club? club;
  final bool isCancelling;

  /// Why the last organizer action failed (shown in a snackbar).
  final Failure? actionFailure;

  bool get canManage => club?.isOrganizer ?? false;

  /// Organizers and door staff of the club scan tickets at the door
  /// (the API checks the role again on every check-in).
  bool get canScan => canManage || (club?.isStaff ?? false);

  EventDetailLoaded copyWith({
    bool? isCancelling,
    Failure? actionFailure,
    bool clearActionFailure = false,
  }) {
    return EventDetailLoaded(
      event: event,
      club: club,
      isCancelling: isCancelling ?? this.isCancelling,
      actionFailure: clearActionFailure
          ? null
          : (actionFailure ?? this.actionFailure),
    );
  }

  @override
  List<Object?> get props => [event, club, isCancelling, actionFailure];
}

final class EventDetailFailure extends EventDetailState {
  const EventDetailFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
