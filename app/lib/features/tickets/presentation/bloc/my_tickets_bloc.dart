import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/tickets_usecases.dart';

part 'my_tickets_event.dart';
part 'my_tickets_state.dart';

/// "My tickets": list, pagination and cancellation with an OPTIMISTIC
/// UPDATE and ROLLBACK (F8). Without network, the copy saved on the phone is
/// shown (with its date), so tickets and QR codes are usable at the door.
///
/// Cancellation:
///
/// 1. the ticket is shown as cancelled immediately (no waiting);
/// 2. the request is sent;
/// 3. success: nothing to change, the screen was already right;
///    failure: the ticket is put back exactly as it was and the reason is
///    shown (e.g. 409 "already used", or no network).
class MyTicketsBloc extends Bloc<MyTicketsEvent, MyTicketsState> {
  MyTicketsBloc({
    required this._getMyTickets,
    required this._getCachedMyTickets,
    required this._cancelTicket,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const MyTicketsState()) {
    on<MyTicketsStarted>(_onLoad, transformer: droppable());
    on<MyTicketsRefreshed>(_onLoad, transformer: droppable());
    on<MyTicketsNextPageRequested>(_onNextPage, transformer: droppable());
    // Default (concurrent): two DIFFERENT tickets may be cancelled at the same
    // time. The same ticket twice is refused by `pendingCancelIds` below.
    on<MyTicketCancelRequested>(_onCancel);
  }

  final GetMyTickets _getMyTickets;
  final GetCachedMyTickets _getCachedMyTickets;
  final CancelTicket _cancelTicket;
  final DateTime Function() _now;

  /// Same role as in EventsBloc: answers for an older list are ignored.
  int _version = 0;

  Future<void> _onLoad(
    MyTicketsEvent event,
    Emitter<MyTicketsState> emit,
  ) async {
    final version = ++_version;
    // A refresh keeps the current tickets visible (with a progress bar).
    emit(
      state.copyWith(
        status: MyTicketsStatus.loading,
        isLoadingMore: false,
        clearFailure: true,
      ),
    );
    final result = await _getMyTickets(page: 1);
    if (version != _version) return;

    switch (result) {
      case Ok(:final value):
        emit(
          state.copyWith(
            status: MyTicketsStatus.success,
            tickets: value.items,
            page: value.page,
            hasMore: value.hasMore,
            clearCachedAt: true,
          ),
        );
      case Err(:final failure) when state.tickets.isNotEmpty:
        emit(state.copyWith(status: MyTicketsStatus.success, failure: failure));
      case Err(failure: final NetworkFailure failure):
        // Offline and nothing on screen: the copy saved on the phone.
        final cached = await _getCachedMyTickets();
        if (version != _version) return;
        if (cached == null) {
          emit(
            state.copyWith(status: MyTicketsStatus.failure, failure: failure),
          );
          return;
        }
        emit(
          state.copyWith(
            status: MyTicketsStatus.success,
            tickets: cached.tickets,
            page: 1,
            hasMore: false,
            cachedAt: cached.savedAt,
            failure: failure,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(status: MyTicketsStatus.failure, failure: failure));
    }
  }

  Future<void> _onNextPage(
    MyTicketsNextPageRequested event,
    Emitter<MyTicketsState> emit,
  ) async {
    if (state.status != MyTicketsStatus.success ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    final version = _version;
    emit(state.copyWith(isLoadingMore: true, clearFailure: true));
    final result = await _getMyTickets(page: state.page + 1);
    if (version != _version) return;

    switch (result) {
      case Ok(:final value):
        final known = {for (final t in state.tickets) t.id};
        emit(
          state.copyWith(
            tickets: [
              ...state.tickets,
              ...value.items.where((t) => !known.contains(t.id)),
            ],
            page: value.page,
            hasMore: value.hasMore,
            isLoadingMore: false,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(isLoadingMore: false, failure: failure));
    }
  }

  Future<void> _onCancel(
    MyTicketCancelRequested event,
    Emitter<MyTicketsState> emit,
  ) async {
    final original = state.tickets
        .where((t) => t.id == event.ticketId)
        .firstOrNull;
    if (original == null ||
        !original.canCancel ||
        state.pendingCancelIds.contains(original.id)) {
      return; // unknown, already cancelled/used, or already being cancelled
    }

    // 1. Optimistic: show the ticket as cancelled right away.
    emit(
      state.copyWith(
        tickets: _replace(state.tickets, original.asCancelled(_now())),
        pendingCancelIds: {...state.pendingCancelIds, original.id},
        clearCancelFailure: true,
      ),
    );

    // 2. Ask the server.
    final result = await _cancelTicket(original.id);
    final pending = {...state.pendingCancelIds}..remove(original.id);

    // 3. Confirm, or roll back to the ticket as it was before.
    switch (result) {
      case Ok():
        emit(state.copyWith(pendingCancelIds: pending));
      case Err(:final failure):
        emit(
          state.copyWith(
            tickets: _replace(state.tickets, original),
            pendingCancelIds: pending,
            cancelFailure: failure,
          ),
        );
    }
  }

  /// [tickets] with the ticket of the same id replaced by [ticket] (if it is
  /// still in the list: a refresh may have happened meanwhile).
  static List<Ticket> _replace(List<Ticket> tickets, Ticket ticket) => [
    for (final t in tickets) t.id == ticket.id ? ticket : t,
  ];
}
