import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/event_dashboard.dart';
import '../../domain/usecases/dashboard_usecases.dart';

/// Organizer dashboard of one event. A refresh keeps the figures on screen.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._getDashboard) : super(const DashboardLoading());

  final GetEventDashboard _getDashboard;

  Future<void> load(String eventId) async {
    final previous = state;
    if (previous is! DashboardLoaded) emit(const DashboardLoading());
    final result = await _getDashboard(eventId);
    emit(switch (result) {
      Ok(:final value) => DashboardLoaded(value),
      // Keep the last figures if we had some; say why the refresh failed.
      Err(:final failure) when previous is DashboardLoaded => DashboardLoaded(
        previous.dashboard,
        refreshFailure: failure,
      ),
      Err(:final failure) => DashboardFailure(failure),
    });
  }
}

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

final class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

final class DashboardLoaded extends DashboardState {
  const DashboardLoaded(this.dashboard, {this.refreshFailure});

  final EventDashboard dashboard;
  final Failure? refreshFailure;

  @override
  List<Object?> get props => [dashboard, refreshFailure];
}

/// e.g. 403 for someone who is not an organizer of the club.
final class DashboardFailure extends DashboardState {
  const DashboardFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
