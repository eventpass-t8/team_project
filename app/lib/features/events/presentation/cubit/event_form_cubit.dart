import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/entities/event_draft.dart';
import '../../domain/usecases/events_usecases.dart';

/// Create an event in a club, or edit an existing one (organizers).
///
/// A server 422 arrives as a [ValidationFailure] whose `fieldErrors` the page
/// shows under the matching fields (F10); a 409 (e.g. capacity below the
/// confirmed registrations) is shown as a message.
class EventFormCubit extends Cubit<EventFormState> {
  EventFormCubit({
    required this._getEvent,
    required this._createEvent,
    required this._updateEvent,
  }) : super(const EventFormLoading());

  final GetEvent _getEvent;
  final CreateEvent _createEvent;
  final UpdateEvent _updateEvent;

  String? _clubId;
  String? _eventId;

  /// New event in [clubId].
  void startCreate(String clubId) {
    _clubId = clubId;
    _eventId = null;
    emit(const EventFormReady());
  }

  /// Edit [eventId]: load it first to fill the form.
  Future<void> startEdit(String eventId) async {
    _eventId = eventId;
    _clubId = null;
    emit(const EventFormLoading());
    final result = await _getEvent(eventId);
    emit(switch (result) {
      Ok(:final value) => EventFormReady(initial: value),
      Err(:final failure) => EventFormLoadFailure(failure),
    });
  }

  Future<void> submit(EventDraft draft) async {
    final current = state;
    if (current is! EventFormReady || current.isSubmitting) return;
    emit(current.copyWith(isSubmitting: true, clearFailure: true));

    final eventId = _eventId;
    final result = eventId != null
        ? await _updateEvent(eventId, draft)
        : await _createEvent(_clubId!, draft);

    emit(switch (result) {
      Ok(:final value) => EventFormSaved(value),
      Err(:final failure) => current.copyWith(
        isSubmitting: false,
        failure: failure,
      ),
    });
  }
}

sealed class EventFormState extends Equatable {
  const EventFormState();

  @override
  List<Object?> get props => [];
}

/// Loading the event to edit.
final class EventFormLoading extends EventFormState {
  const EventFormLoading();
}

final class EventFormLoadFailure extends EventFormState {
  const EventFormLoadFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// The form is shown. [initial] is the event being edited (`null` = new).
final class EventFormReady extends EventFormState {
  const EventFormReady({this.initial, this.isSubmitting = false, this.failure});

  final CampusEvent? initial;
  final bool isSubmitting;
  final Failure? failure;

  bool get isEditing => initial != null;

  /// Server messages per field (422), shown under the fields.
  Map<String, String> get fieldErrors => switch (failure) {
    ValidationFailure(:final fieldErrors) => fieldErrors,
    _ => const {},
  };

  EventFormReady copyWith({
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return EventFormReady(
      initial: initial,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [initial, isSubmitting, failure];
}

/// Saved: the page closes and the previous screen reloads.
final class EventFormSaved extends EventFormState {
  const EventFormSaved(this.event);

  final CampusEvent event;

  @override
  List<Object?> get props => [event];
}
