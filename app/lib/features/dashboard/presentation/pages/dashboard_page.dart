import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/state_views.dart';
import '../../../events/presentation/widgets/event_card.dart';
import '../../domain/entities/event_dashboard.dart';
import '../cubit/dashboard_cubit.dart';
import '../../../../core/widgets/app_icon.dart';

/// Registrations and attendance of one event, for its organizers.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: BlocConsumer<DashboardCubit, DashboardState>(
        listenWhen: (_, current) =>
            current is DashboardLoaded && current.refreshFailure != null,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text((state as DashboardLoaded).refreshFailure!.message),
            ),
          ),
        builder: (context, state) => switch (state) {
          DashboardLoading() => const LoadingView(),
          DashboardFailure(:final failure) => ErrorView(
            message: failure.message,
            onRetry: () => cubit.load(eventId),
          ),
          DashboardLoaded(:final dashboard) => RefreshIndicator(
            onRefresh: () => cubit.load(eventId),
            child: _DashboardView(dashboard: dashboard),
          ),
        },
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView({required this.dashboard});

  final EventDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = dashboard;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(d.title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(formatEventDate(context, d.startsAt)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.7,
          children: [
            _Tile(
              label: 'Confirmed',
              value: d.capacity == null
                  ? '${d.confirmed}'
                  : '${d.confirmed} / ${d.capacity}',
              icon: AppIcons.register,
            ),
            _Tile(
              label: 'Waiting list',
              value: '${d.waitlisted}',
              icon: AppIcons.hourglass,
            ),
            _Tile(
              label: 'Checked in',
              value: '${d.checkedIn}',
              icon: AppIcons.scan,
            ),
            _Tile(
              label: 'Cancelled',
              value: '${d.cancelled}',
              icon: AppIcons.cancel,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _AttendanceCard(dashboard: d),
        const SizedBox(height: 16),
        _RegistrationsChart(days: d.registrationsPerDay),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final AppIconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                AppIcon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
              ],
            ),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.dashboard});

  final EventDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final rate = dashboard.attendanceRate;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attendance', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (rate == null)
              const Text('No confirmed registration yet.')
            else ...[
              LinearProgressIndicator(
                value: rate,
                minHeight: 10,
                borderRadius: BorderRadius.circular(5),
                semanticsLabel: 'Attendance',
                semanticsValue: '${(rate * 100).round()} percent',
              ),
              const SizedBox(height: 8),
              Text(
                '${dashboard.checkedIn} of ${dashboard.confirmed} confirmed '
                'attendees came (${(rate * 100).round()} %)',
              ),
            ],
            if (dashboard.seatsLeft != null) ...[
              const SizedBox(height: 8),
              Text('${dashboard.seatsLeft} places left'),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small bar chart of registrations per day, drawn with plain widgets
/// (no chart package needed for a few bars). Each bar has its number written
/// on it: the figure is readable without the bar.
class _RegistrationsChart extends StatelessWidget {
  const _RegistrationsChart({required this.days});

  final List<DailyCount> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final shown = days.length > 14 ? days.sublist(days.length - 14) : days;
    final maxCount = shown.fold<int>(1, (m, d) => d.count > m ? d.count : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registrations per day', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              const Text('No registration yet.')
            else
              SizedBox(
                height: 160,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final day in shown)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${day.count}',
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 110 * day.count / maxCount,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                localizations
                                    .formatShortMonthDay(day.date)
                                    .replaceAll(' ', '\n'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
