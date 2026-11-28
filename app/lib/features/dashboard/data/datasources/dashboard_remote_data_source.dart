import 'package:dio/dio.dart';

import '../models/event_dashboard_model.dart';

/// Talks to GET /events/:eventId/dashboard.
class DashboardRemoteDataSource {
  const DashboardRemoteDataSource(this._dio);

  final Dio _dio;

  Future<EventDashboardModel> fetch(String eventId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/events/$eventId/dashboard',
    );
    return EventDashboardModel.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  }
}
