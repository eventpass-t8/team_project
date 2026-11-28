import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/core/error/failure.dart';
import 'package:eventpass/core/result/result.dart';
import 'package:eventpass/features/dashboard/data/models/event_dashboard_model.dart';
import 'package:eventpass/features/dashboard/domain/entities/event_dashboard.dart';
import 'package:eventpass/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:eventpass/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:eventpass/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDashboardRepository extends Mock implements DashboardRepository {}

/// As sent by GET /events/:eventId/dashboard.
final json = <String, dynamic>{
  'eventId': 'e1',
  'title': 'Jazz night',
  'status': 'published',
  'startsAt': '2026-12-01T18:00:00.000Z',
  'capacity': 2,
  'confirmed': 2,
  'waitlisted': 1,
  'cancelled': 1,
  'checkedIn': 1,
  'seatsLeft': 0,
  'attendanceRate': 0.5,
  'registrationsPerDay': [
    {'date': '2026-11-25', 'count': 3},
    {'date': '2026-11-26', 'count': 1},
  ],
};

void main() {
  late MockDashboardRepository repository;
  final dashboard = EventDashboardModel.fromJson(json);
  const forbidden = ServerFailure('You do not have the required role');

  setUp(() => repository = MockDashboardRepository());

  test('model: reads the API figures', () {
    expect(dashboard.confirmed, 2);
    expect(dashboard.attendanceRate, 0.5);
    expect(dashboard.registrationsPerDay, [
      DailyCount(date: DateTime.parse('2026-11-25'), count: 3),
      DailyCount(date: DateTime.parse('2026-11-26'), count: 1),
    ]);
  });

  test('model: an integer rate (1) and no rate (null) are both read', () {
    final full = EventDashboardModel.fromJson({...json, 'attendanceRate': 1});
    final none = EventDashboardModel.fromJson({
      ...json,
      'attendanceRate': null,
      'capacity': null,
      'seatsLeft': null,
    });

    expect(full.attendanceRate, 1.0);
    expect(none.attendanceRate, isNull);
    expect(none.capacity, isNull);
  });

  DashboardCubit build() => DashboardCubit(GetEventDashboard(repository));

  blocTest<DashboardCubit, DashboardState>(
    'success: the figures',
    setUp: () => when(
      () => repository.getDashboard('e1'),
    ).thenAnswer((_) async => Ok(dashboard)),
    build: build,
    act: (cubit) => cubit.load('e1'),
    expect: () => [const DashboardLoading(), DashboardLoaded(dashboard)],
  );

  blocTest<DashboardCubit, DashboardState>(
    'not an organizer (403): the error state with the reason',
    setUp: () => when(
      () => repository.getDashboard('e1'),
    ).thenAnswer((_) async => const Err(forbidden)),
    build: build,
    act: (cubit) => cubit.load('e1'),
    expect: () => [const DashboardLoading(), const DashboardFailure(forbidden)],
  );

  blocTest<DashboardCubit, DashboardState>(
    'a failed refresh keeps the last figures and says why',
    setUp: () => when(
      () => repository.getDashboard('e1'),
    ).thenAnswer((_) async => const Err(NetworkFailure())),
    build: build,
    seed: () => DashboardLoaded(dashboard),
    act: (cubit) => cubit.load('e1'),
    expect: () => [
      DashboardLoaded(dashboard, refreshFailure: const NetworkFailure()),
    ],
  );
}
