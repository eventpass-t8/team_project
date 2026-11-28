import '../../../../core/network/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/event_dashboard.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_data_source.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._remote);

  final DashboardRemoteDataSource _remote;

  @override
  Future<Result<EventDashboard>> getDashboard(String eventId) =>
      guard<EventDashboard>(() => _remote.fetch(eventId));
}
