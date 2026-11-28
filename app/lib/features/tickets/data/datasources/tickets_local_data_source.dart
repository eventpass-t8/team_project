import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/ticket_model.dart';

/// Keeps the first page of "My tickets" on the phone, so the tickets (and
/// their saved QR codes) can be opened at the door without network.
///
/// Tickets are personal: they go to secure storage, under a key per user,
/// so another account signed in on the same phone never sees them.
class TicketsLocalDataSource {
  const TicketsLocalDataSource(this._storage);

  /// Bump the version when the stored JSON shape changes.
  static String _key(String userId) => 'tickets.mine.v1.$userId';

  final FlutterSecureStorage _storage;

  Future<void> save(
    String userId,
    List<TicketModel> tickets,
    DateTime savedAt,
  ) {
    return _storage.write(
      key: _key(userId),
      value: jsonEncode({
        'savedAt': savedAt.toUtc().toIso8601String(),
        'tickets': [for (final ticket in tickets) ticket.toJson()],
      }),
    );
  }

  /// `null` when nothing was saved for this user. Throws if the stored value
  /// is corrupt (the repository treats that as "nothing saved").
  Future<({List<TicketModel> tickets, DateTime savedAt})?> read(
    String userId,
  ) async {
    final raw = await _storage.read(key: _key(userId));
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (
      tickets: [
        for (final item in json['tickets'] as List<dynamic>)
          TicketModel.fromJson(item as Map<String, dynamic>),
      ],
      savedAt: DateTime.parse(json['savedAt'] as String).toLocal(),
    );
  }
}
