import '../../../../core/result/result.dart';
import '../entities/event_dashboard.dart';
import '../repositories/dashboard_repository.dart';

class GetEventDashboard {
  const GetEventDashboard(this._repository);

  final DashboardRepository _repository;

  Future<Result<EventDashboard>> call(String eventId) =>
      _repository.getDashboard(eventId);
}
