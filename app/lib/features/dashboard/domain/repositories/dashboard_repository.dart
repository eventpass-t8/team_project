import '../../../../core/result/result.dart';
import '../entities/event_dashboard.dart';

abstract interface class DashboardRepository {
  /// Organizers of the event's club only (403 otherwise, checked by the API).
  Future<Result<EventDashboard>> getDashboard(String eventId);
}
