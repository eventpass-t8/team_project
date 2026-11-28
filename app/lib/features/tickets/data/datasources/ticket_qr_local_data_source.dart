import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the last QR code of each ticket on the phone, so it can be shown at
/// the door without network.
///
/// The code works as an entry pass until the end of the event, so it goes to
/// secure storage (like the session tokens), not to shared_preferences.
class TicketQrLocalDataSource {
  const TicketQrLocalDataSource(this._storage);

  /// Bump the version when the stored JSON shape changes.
  static String _key(String ticketId) => 'tickets.qr.v1.$ticketId';

  final FlutterSecureStorage _storage;

  Future<void> save(String ticketId, String token, DateTime savedAt) {
    return _storage.write(
      key: _key(ticketId),
      value: jsonEncode({
        'token': token,
        'savedAt': savedAt.toUtc().toIso8601String(),
      }),
    );
  }

  /// `null` when nothing was saved for this ticket. Throws if the stored
  /// value is corrupt (the repository treats that as "nothing saved").
  Future<({String token, DateTime savedAt})?> read(String ticketId) async {
    final raw = await _storage.read(key: _key(ticketId));
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (
      token: json['token'] as String,
      savedAt: DateTime.parse(json['savedAt'] as String).toLocal(),
    );
  }

  Future<void> delete(String ticketId) => _storage.delete(key: _key(ticketId));
}
