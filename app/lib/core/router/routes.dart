/// Every path of the app, in one place. Features import THIS file (not the
/// router) to navigate, so a path is never typed twice.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';

  // The three tabs of the signed-in area (bottom navigation bar).
  /// The events list (signed-in home).
  static const home = '/home';
  static const tickets = '/tickets';
  static const clubs = '/clubs';

  // Pages opened on top of the tabs.
  static String event(String eventId) => '/events/$eventId';
  static String ticketQr(String ticketId) => '/tickets/$ticketId/qr';
  static String editEvent(String eventId) => '/events/$eventId/edit';
  static String dashboard(String eventId) => '/events/$eventId/dashboard';
  static String club(String clubId) => '/clubs/$clubId';
  static String newEvent(String clubId) => '/clubs/$clubId/new-event';

  /// Member 4: QR scanner and offline check-in outbox.
  static const checkIn = '/check-in';
}
