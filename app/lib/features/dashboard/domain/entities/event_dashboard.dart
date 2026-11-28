import 'package:equatable/equatable.dart';

/// Figures of one event for its organizers, all computed by the server
/// (one MongoDB aggregation, GET /events/:eventId/dashboard).
class EventDashboard extends Equatable {
  const EventDashboard({
    required this.eventId,
    required this.title,
    required this.status,
    required this.startsAt,
    required this.capacity,
    required this.confirmed,
    required this.waitlisted,
    required this.cancelled,
    required this.checkedIn,
    required this.seatsLeft,
    required this.attendanceRate,
    required this.registrationsPerDay,
  });

  final String eventId;
  final String title;
  final String status;
  final DateTime startsAt;

  /// `null` = unlimited.
  final int? capacity;
  final int confirmed;
  final int waitlisted;
  final int cancelled;
  final int checkedIn;
  final int? seatsLeft;

  /// checkedIn / confirmed, between 0 and 1; `null` before anyone confirmed.
  final double? attendanceRate;
  final List<DailyCount> registrationsPerDay;

  @override
  List<Object?> get props => [
    eventId,
    title,
    status,
    startsAt,
    capacity,
    confirmed,
    waitlisted,
    cancelled,
    checkedIn,
    seatsLeft,
    attendanceRate,
    registrationsPerDay,
  ];
}

/// Registrations made on one day (UTC date, `YYYY-MM-DD`).
class DailyCount extends Equatable {
  const DailyCount({required this.date, required this.count});

  final DateTime date;
  final int count;

  @override
  List<Object?> get props => [date, count];
}
