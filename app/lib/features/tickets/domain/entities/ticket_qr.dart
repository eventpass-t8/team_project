import 'package:equatable/equatable.dart';

/// The QR code of a confirmed ticket, shown at the door (Member 4 scans it).
///
/// [token] is a signed JWT made by the server (`GET /tickets/:id/qr`): the
/// app only draws it, it never reads or checks what is inside.
class TicketQr extends Equatable {
  const TicketQr({required this.token, this.savedAt});

  final String token;

  /// Set when the code comes from the copy saved on the phone because the
  /// server could not be reached (the door often has a bad connection).
  final DateTime? savedAt;

  bool get isSavedCopy => savedAt != null;

  @override
  List<Object?> get props => [token, savedAt];
}
