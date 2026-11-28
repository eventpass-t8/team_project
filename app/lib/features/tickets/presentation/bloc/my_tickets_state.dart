part of 'my_tickets_bloc.dart';

enum MyTicketsStatus { loading, success, failure }

/// State of "My tickets". Same idea as EventsState: one class with a
/// status, because the loaded tickets must survive a refresh, a next page
/// or a cancellation in progress.
final class MyTicketsState extends Equatable {
  const MyTicketsState({
    this.status = MyTicketsStatus.loading,
    this.tickets = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
    this.pendingCancelIds = const {},
    this.cancelFailure,
    this.cachedAt,
  });

  final MyTicketsStatus status;
  final List<Ticket> tickets;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// Why the list (or its next page) could not be loaded.
  final Failure? failure;

  /// Tickets shown as cancelled while the server has not confirmed yet
  /// (optimistic update). Their button is disabled.
  final Set<String> pendingCancelIds;

  /// Why the last cancellation was refused (the ticket was put back).
  final Failure? cancelFailure;

  /// Set while the list shown is the copy saved on the phone (offline).
  final DateTime? cachedAt;

  MyTicketsState copyWith({
    MyTicketsStatus? status,
    List<Ticket>? tickets,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    Failure? failure,
    bool clearFailure = false,
    Set<String>? pendingCancelIds,
    Failure? cancelFailure,
    bool clearCancelFailure = false,
    DateTime? cachedAt,
    bool clearCachedAt = false,
  }) {
    return MyTicketsState(
      status: status ?? this.status,
      tickets: tickets ?? this.tickets,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
      pendingCancelIds: pendingCancelIds ?? this.pendingCancelIds,
      cancelFailure: clearCancelFailure
          ? null
          : (cancelFailure ?? this.cancelFailure),
      cachedAt: clearCachedAt ? null : (cachedAt ?? this.cachedAt),
    );
  }

  @override
  List<Object?> get props => [
    status,
    tickets,
    page,
    hasMore,
    isLoadingMore,
    failure,
    pendingCancelIds,
    cancelFailure,
    cachedAt,
  ];
}
