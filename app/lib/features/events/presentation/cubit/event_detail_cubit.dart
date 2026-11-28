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
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const EventDetailLoading());

  final GetEvent _getEvent;
  final GetClub _getClub;
  final CancelEvent _cancelEvent;

  /// Injected so tests decide whether the event is over.
  final DateTime Function() _now;

  /// [initial]: the event as already shown by the list it was tapped in.
  /// It is displayed at once (no spinner) and then refreshed; if the refresh
  /// fails (offline), it stays on screen with a note instead of an error.
  Future<void> load(String eventId, {CampusEvent? initial}) async {
    if (initial != null && initial.id == eventId) {
      emit(_loaded(initial, club: null, isRefreshing: true));
    } else {
      emit(const EventDetailLoading());
    }
    final result = await _getEvent(eventId);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final event):
        emit(_loaded(event, club: await _clubOf(event)));
      case Err(:final failure) when initial != null && initial.id == eventId:
        emit(_loaded(initial, club: null, refreshFailure: failure));
      case Err(:final failure):
        emit(EventDetailFailure(failure));
    }
  }

  /// Reloads WITHOUT a spinner: the event stays visible (e.g. the places
  /// left after a registration). A failure keeps the event, with a note.
  Future<void> refresh() async {
    final current = state;
    if (current is! EventDetailLoaded) return;
    emit(current.copyWith(isRefreshing: true, clearRefreshFailure: true));
    final result = await _getEvent(current.event.id);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final event):
        emit(_loaded(event, club: current.club ?? await _clubOf(event)));
      case Err(:final failure):
        emit(current.copyWith(isRefreshing: false, refreshFailure: failure));
    }
  }

  /// The club is extra information: if it fails, the event is still shown
  /// (without the organizer actions).
  Future<Club?> _clubOf(CampusEvent event) async =>
      switch (await _getClub(event.clubId)) {
        Ok(:final value) => value,
        Err() => null,
      };

  EventDetailLoaded _loaded(
    CampusEvent event, {
    required Club? club,
    bool isRefreshing = false,
    Failure? refreshFailure,
  }) => EventDetailLoaded(
    event: event,
    club: club,
    isOver: !event.endsAt.isAfter(_now()),
    isRefreshing: isRefreshing,
    refreshFailure: refreshFailure,
  );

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
    this.isOver = false,
    this.isRefreshing = false,
    this.refreshFailure,
    this.isCancelling = false,
    this.actionFailure,
  });

  final CampusEvent event;

  /// `null` if the club could not be loaded.
  final Club? club;

  /// The event has ended: the server refuses registrations (EVENT_CLOSED),
  /// so the page says so instead of offering a button that would fail.
  final bool isOver;

  /// A reload is running while the event stays visible.
  final bool isRefreshing;

  /// Why the last reload failed (e.g. offline): the event shown may be old.
  final Failure? refreshFailure;
  final bool isCancelling;

  /// Why the last organizer action failed (shown in a snackbar).
  final Failure? actionFailure;

  bool get canManage => club?.isOrganizer ?? false;

  /// Organizers and door staff of the club scan tickets at the door
  /// (the API checks the role again on every check-in).
  bool get canScan => canManage || (club?.isStaff ?? false);

  EventDetailLoaded copyWith({
    bool? isRefreshing,
    Failure? refreshFailure,
    bool clearRefreshFailure = false,
    bool? isCancelling,
    Failure? actionFailure,
    bool clearActionFailure = false,
  }) {
    return EventDetailLoaded(
      event: event,
      club: club,
      isOver: isOver,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      refreshFailure: clearRefreshFailure
          ? null
          : (refreshFailure ?? this.refreshFailure),
      isCancelling: isCancelling ?? this.isCancelling,
      actionFailure: clearActionFailure
          ? null
          : (actionFailure ?? this.actionFailure),
    );
  }

  @override
  List<Object?> get props => [
    event,
    club,
    isOver,
    isRefreshing,
    refreshFailure,
    isCancelling,
    actionFailure,
  ];
}

final class EventDetailFailure extends EventDetailState {
  const EventDetailFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
