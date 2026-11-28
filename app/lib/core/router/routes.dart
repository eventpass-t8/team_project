/// Every path of the app, in one place. Features import THIS file (not the
/// router) to navigate, so a path is never typed twice.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';

  // The four tabs of the signed-in area (bottom navigation bar).
  /// The events list (signed-in home).
  static const home = '/home';
  static const tickets = '/tickets';
  static const clubs = '/clubs';
  static const profile = '/profile';

  // Pages opened on top of the tabs.
  static String event(String eventId) => '/events/$eventId';
  static String ticketQr(String ticketId) => '/tickets/$ticketId/qr';
  static String editEvent(String eventId) => '/events/$eventId/edit';
  static String dashboard(String eventId) => '/events/$eventId/dashboard';
  static String club(String clubId) => '/clubs/$clubId';
  static String newEvent(String clubId) => '/clubs/$clubId/new-event';

  /// Member 4's QR scanner and offline outbox, for one event (organizer and
  /// door staff open it from the event details).
  static String checkIn(String eventId) => '/events/$eventId/check-in';
}
