import 'package:equatable/equatable.dart';

import '../../../events/domain/entities/campus_event.dart';

/// A registration to an event (one per event and attendee, API ADR-037).
class Ticket extends Equatable {
  const Ticket({
    required this.id,
    required this.eventId,
    required this.clubId,
    required this.status,
    required this.waitlistPosition,
    required this.createdAt,
    this.confirmedAt,
    this.cancelledAt,
    this.checkedInAt,
    this.event,
  });

  final String id;
  final String eventId;
  final String clubId;

  /// `confirmed`, `waitlisted` or `cancelled` (computed by the server).
  final String status;

  /// 1 = next to be promoted; `null` unless waitlisted.
  final int? waitlistPosition;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;

  /// Set once, when door staff scan the ticket (Member 4).
  final DateTime? checkedInAt;

  /// The event of the ticket, for display (title, date, place). `null` if it
  /// could not be loaded: the ticket is still shown.
  final CampusEvent? event;

  bool get isConfirmed => status == 'confirmed';
  bool get isWaitlisted => status == 'waitlisted';
  bool get isCancelled => status == 'cancelled';
  bool get isCheckedIn => checkedInAt != null;

  /// Same rule as the API: a used ticket can never be cancelled (I5).
  bool get canCancel => !isCancelled && !isCheckedIn;

  Ticket copyWith({String? status, int? waitlistPosition}) {
    return Ticket(
      id: id,
      eventId: eventId,
      clubId: clubId,
      status: status ?? this.status,
      waitlistPosition: waitlistPosition ?? this.waitlistPosition,
      createdAt: createdAt,
      confirmedAt: confirmedAt,
      cancelledAt: cancelledAt,
      checkedInAt: checkedInAt,
      event: event,
    );
  }

  /// The ticket as it will be once cancelled (used by the optimistic update).
  Ticket asCancelled(DateTime at) => Ticket(
    id: id,
    eventId: eventId,
    clubId: clubId,
    status: 'cancelled',
    waitlistPosition: null,
    createdAt: createdAt,
    confirmedAt: confirmedAt,
    cancelledAt: at,
    checkedInAt: checkedInAt,
    event: event,
  );

  @override
  List<Object?> get props => [
    id,
    eventId,
    clubId,
    status,
    waitlistPosition,
    createdAt,
    confirmedAt,
    cancelledAt,
    checkedInAt,
    event,
  ];
}
