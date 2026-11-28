import 'package:equatable/equatable.dart';

/// What an organizer types in the event form: the fields they may set.
/// `status`, `confirmedCount`... are never part of it: only the server
/// changes them (the API also drops unknown fields, A4).
class EventDraft extends Equatable {
  const EventDraft({
    required this.title,
    required this.description,
    required this.location,
    required this.startsAt,
    required this.endsAt,
    required this.capacity,
  });

  final String title;
  final String description;
  final String location;
  final DateTime startsAt;
  final DateTime endsAt;

  /// `null` = unlimited places.
  final int? capacity;

  @override
  List<Object?> get props => [
    title,
    description,
    location,
    startsAt,
    endsAt,
    capacity,
  ];
}
