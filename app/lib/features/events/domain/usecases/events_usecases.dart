import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../entities/campus_event.dart';
import '../entities/event_draft.dart';
import '../repositories/events_repository.dart';

// One class = one thing the user can do (lab §3.5).

class GetEvents {
  const GetEvents(this._repository);

  final EventsRepository _repository;

  Future<Result<Paginated<CampusEvent>>> call({
    required int page,
    String query = '',
    bool upcomingOnly = false,
    String? clubId,
  }) {
    return _repository.getEvents(
      page: page,
      query: query.trim(),
      upcomingOnly: upcomingOnly,
      clubId: clubId,
    );
  }
}

class GetCachedEvents {
  const GetCachedEvents(this._repository);

  final EventsRepository _repository;

  Future<CachedEvents?> call() => _repository.getCachedEvents();
}

class GetEvent {
  const GetEvent(this._repository);

  final EventsRepository _repository;

  Future<Result<CampusEvent>> call(String eventId) =>
      _repository.getEvent(eventId);
}

class CreateEvent {
  const CreateEvent(this._repository);

  final EventsRepository _repository;

  Future<Result<CampusEvent>> call(String clubId, EventDraft draft) =>
      _repository.createEvent(clubId, _trimmed(draft));
}

class UpdateEvent {
  const UpdateEvent(this._repository);

  final EventsRepository _repository;

  Future<Result<CampusEvent>> call(String eventId, EventDraft draft) =>
      _repository.updateEvent(eventId, _trimmed(draft));
}

class CancelEvent {
  const CancelEvent(this._repository);

  final EventsRepository _repository;

  Future<Result<void>> call(String eventId) => _repository.cancelEvent(eventId);
}

EventDraft _trimmed(EventDraft draft) => EventDraft(
  title: draft.title.trim(),
  description: draft.description.trim(),
  location: draft.location.trim(),
  startsAt: draft.startsAt,
  endsAt: draft.endsAt,
  capacity: draft.capacity,
);
