import '../../domain/entities/event_dashboard.dart';

/// JSON of GET /events/:eventId/dashboard (api/src/modules/dashboard).
class EventDashboardModel extends EventDashboard {
  const EventDashboardModel({
    required super.eventId,
    required super.title,
    required super.status,
    required super.startsAt,
    required super.capacity,
    required super.confirmed,
    required super.waitlisted,
    required super.cancelled,
    required super.checkedIn,
    required super.seatsLeft,
    required super.attendanceRate,
    required super.registrationsPerDay,
  });

  factory EventDashboardModel.fromJson(Map<String, dynamic> json) {
    return EventDashboardModel(
      eventId: json['eventId'] as String,
      title: json['title'] as String,
      status: json['status'] as String,
      startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
      capacity: json['capacity'] as int?,
      confirmed: json['confirmed'] as int,
      waitlisted: json['waitlisted'] as int,
      cancelled: json['cancelled'] as int,
      checkedIn: json['checkedIn'] as int,
      seatsLeft: json['seatsLeft'] as int?,
      // JSON numbers: 1 and 0.5 are both possible.
      attendanceRate: (json['attendanceRate'] as num?)?.toDouble(),
      registrationsPerDay: [
        for (final row in json['registrationsPerDay'] as List<dynamic>)
          DailyCount(
            date: DateTime.parse(
              (row as Map<String, dynamic>)['date'] as String,
            ),
            count: row['count'] as int,
          ),
      ],
    );
  }
}
