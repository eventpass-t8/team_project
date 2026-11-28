import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/ticket_qr.dart';
import '../../domain/usecases/tickets_usecases.dart';

sealed class TicketQrState extends Equatable {
  const TicketQrState();

  @override
  List<Object?> get props => [];
}

final class TicketQrLoading extends TicketQrState {
  const TicketQrLoading();
}

final class TicketQrLoaded extends TicketQrState {
  const TicketQrLoaded(this.qr);

  final TicketQr qr;

  @override
  List<Object?> get props => [qr];
}

final class TicketQrFailure extends TicketQrState {
  const TicketQrFailure(this.failure);

  final Failure failure;

  /// The ticket is waitlisted or cancelled: retrying will not help.
  bool get isNotConfirmed =>
      failure is ApiFailure &&
      (failure as ApiFailure).code == ApiErrorCodes.ticketNotConfirmed;

  @override
  List<Object?> get props => [failure];
}

/// The QR code of one ticket. A Cubit: one action (load), no transformer.
class TicketQrCubit extends Cubit<TicketQrState> {
  TicketQrCubit(this._getTicketQr) : super(const TicketQrLoading());

  final GetTicketQr _getTicketQr;

  Future<void> load(String ticketId) async {
    emit(const TicketQrLoading());
    final result = await _getTicketQr(ticketId);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => TicketQrLoaded(value),
      Err(:final failure) => TicketQrFailure(failure),
    });
  }
}
