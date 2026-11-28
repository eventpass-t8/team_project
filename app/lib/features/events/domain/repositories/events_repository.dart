import '../../../../core/pagination/paginated.dart';
import '../../../../core/result/result.dart';
import '../entities/campus_event.dart';
import '../entities/event_draft.dart';

/// The last events list saved on the device, and when it was saved (F9).
typedef CachedEvents = ({List<CampusEvent> events, DateTime savedAt});

/// What the app needs from "events", without saying HOW (F3).
abstract interface class EventsRepository {
  /// One page of published events, optionally filtered by a text [query],
  /// to events that have not started yet ([upcomingOnly]) and to one club.
  ///
  /// The first page of the unfiltered list is also saved on the device, so
  /// it can be shown the next time the app starts without network (F9).
  Future<Result<Paginated<CampusEvent>>> getEvents({
    required int page,
    String query = '',
    bool upcomingOnly = false,
    String? clubId,
  });

  /// The list saved by [getEvents], or `null` if there is none (or it is
  /// unreadable). Never fails: a missing cache is not an error.
  Future<CachedEvents?> getCachedEvents();

  Future<Result<CampusEvent>> getEvent(String eventId);

  /// Organizer of [clubId] only (checked by the server).
  Future<Result<CampusEvent>> createEvent(String clubId, EventDraft draft);

  /// Organizer of the event's club only (checked by the server).
  Future<Result<CampusEvent>> updateEvent(String eventId, EventDraft draft);

  /// Cancels the event: registration closes, tickets are kept (API).
  Future<Result<void>> cancelEvent(String eventId);
}
