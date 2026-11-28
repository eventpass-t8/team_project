import 'package:dio/dio.dart';

import '../../../../core/pagination/paginated.dart';
import '../../domain/entities/event_draft.dart';
import '../models/campus_event_model.dart';

/// Talks to the `/events` endpoints. Throws DioException on failure; turning
/// exceptions into Failures is the repository's job (lab §3.6).
class EventsRemoteDataSource {
  const EventsRemoteDataSource(this._dio, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Events per page. The API caps `limit` at 100 (A9).
  static const pageSize = 20;

  final Dio _dio;
  final DateTime Function() _now;

  Future<Paginated<CampusEventModel>> fetchEvents({
    required int page,
    String query = '',
    bool upcomingOnly = false,
    String? clubId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/events',
      queryParameters: {
        'page': page,
        'limit': pageSize,
        if (query.isNotEmpty) 'q': query,
        // `from`: events starting at or after this instant (listEventsSchema).
        if (upcomingOnly) 'from': _now().toUtc().toIso8601String(),
        'clubId': ?clubId,
      },
    );
    final body = response.data!;
    final meta = body['meta'] as Map<String, dynamic>;
    return Paginated(
      items: [
        for (final item in body['data'] as List<dynamic>)
          CampusEventModel.fromJson(item as Map<String, dynamic>),
      ],
      page: meta['page'] as int,
      totalPages: meta['totalPages'] as int,
      total: meta['total'] as int,
    );
  }

  Future<CampusEventModel> fetchEvent(String eventId) async {
    final response = await _dio.get<Map<String, dynamic>>('/events/$eventId');
    return _parseOne(response.data!);
  }

  Future<CampusEventModel> createEvent(String clubId, EventDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/events',
      data: {'clubId': clubId, ..._draftJson(draft)},
    );
    return _parseOne(response.data!);
  }

  Future<CampusEventModel> updateEvent(String eventId, EventDraft draft) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/events/$eventId',
      data: _draftJson(draft),
    );
    return _parseOne(response.data!);
  }

  Future<void> cancelEvent(String eventId) async {
    await _dio.delete<void>('/events/$eventId');
  }

  /// Same field names as createEventSchema / updateEventSchema (api).
  Map<String, dynamic> _draftJson(EventDraft draft) => {
    'title': draft.title,
    'description': draft.description,
    'location': draft.location,
    'startsAt': draft.startsAt.toUtc().toIso8601String(),
    'endsAt': draft.endsAt.toUtc().toIso8601String(),
    'capacity': draft.capacity, // null = unlimited
  };

  CampusEventModel _parseOne(Map<String, dynamic> body) =>
      CampusEventModel.fromJson(body['data'] as Map<String, dynamic>);
}
