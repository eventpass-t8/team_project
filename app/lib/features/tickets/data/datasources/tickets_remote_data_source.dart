import 'package:dio/dio.dart';

import '../../../../core/pagination/paginated.dart';
import '../models/ticket_model.dart';

/// Talks to the tickets endpoints (Member 2's module).
class TicketsRemoteDataSource {
  const TicketsRemoteDataSource(this._dio);

  static const pageSize = 20;

  final Dio _dio;

  /// 201 new ticket, 200 already registered: both carry the ticket.
  Future<TicketModel> register(String eventId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/events/$eventId/registrations',
    );
    return TicketModel.fromJson(response.data!['data'] as Map<String, dynamic>);
  }

  /// [eventId] is only a HINT: the API does not filter on it yet (its
  /// query schema drops unknown parameters), so callers must check
  /// `ticket.eventId` themselves.
  Future<Paginated<TicketModel>> fetchMyTickets({
    required int page,
    String? eventId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/tickets/me',
      queryParameters: {'page': page, 'limit': pageSize, 'eventId': ?eventId},
    );
    final body = response.data!;
    final meta = body['meta'] as Map<String, dynamic>;
    return Paginated(
      items: [
        for (final item in body['data'] as List<dynamic>)
          TicketModel.fromJson(item as Map<String, dynamic>),
      ],
      page: meta['page'] as int,
      totalPages: meta['totalPages'] as int,
      total: meta['total'] as int,
    );
  }

  /// 204 No Content.
  Future<void> cancel(String ticketId) async {
    await _dio.delete<void>('/tickets/$ticketId');
  }

  /// Member 4's endpoint: `{ data: { qrToken } }`, only for my confirmed
  /// ticket (409 TICKET_NOT_CONFIRMED otherwise).
  Future<String> fetchQrToken(String ticketId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/tickets/$ticketId/qr',
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    return data['qrToken'] as String;
  }
}
