import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/campus_event.dart';
import '../cubit/event_detail_cubit.dart';
import '../widgets/event_card.dart';

/// Everything about one event, and the organizer actions (edit, cancel) for
/// organizers of its club.
class EventDetailPage extends StatelessWidget {
  const EventDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EventDetailCubit, EventDetailState>(
      listenWhen: (previous, current) =>
          current is EventDetailLoaded && current.actionFailure != null,
      listener: (context, state) =>
          _snack(context, (state as EventDetailLoaded).actionFailure!.message),
      builder: (context, state) => switch (state) {
        EventDetailLoading() => Scaffold(
          appBar: AppBar(),
          body: const LoadingView(),
        ),
        EventDetailFailure(:final failure) => Scaffold(
          appBar: AppBar(),
          body: ErrorView(
            message: failure.message,
            onRetry: () => context.read<EventDetailCubit>().load(eventId),
          ),
        ),
        EventDetailLoaded() => _Loaded(state: state),
      },
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state});

  final EventDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final event = state.event;
    final theme = Theme.of(context);
    final cubit = context.read<EventDetailCubit>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event'),
        actions: [
          if (state.canManage && !event.isCancelled) ...[
            IconButton(
              tooltip: 'Edit event',
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final saved = await context.push<bool>(
                  AppRoutes.editEvent(event.id),
                );
                if (saved == true && !cubit.isClosed) cubit.load(event.id);
              },
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => cubit.load(event.id),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (event.isCancelled)
              Card(
                color: theme.colorScheme.errorContainer,
                child: const ListTile(
                  leading: Icon(Icons.event_busy),
                  title: Text('This event was cancelled'),
                  subtitle: Text('Registration is closed.'),
                ),
              ),
            Text(event.title, style: theme.textTheme.headlineSmall),
            if (state.club != null) ...[
              const SizedBox(height: 4),
              Text(
                'by ${state.club!.name}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            _Info(
              icon: Icons.play_circle_outline,
              label: 'Starts',
              value: formatEventDate(context, event.startsAt),
            ),
            _Info(
              icon: Icons.stop_circle_outlined,
              label: 'Ends',
              value: formatEventDate(context, event.endsAt),
            ),
            _Info(
              icon: Icons.place_outlined,
              label: 'Where',
              value: event.location,
            ),
            _Info(
              icon: Icons.event_seat_outlined,
              label: 'Places',
              value: _placesText(event),
            ),
            const Divider(height: 32),
            Text('About', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              event.description.isEmpty
                  ? 'No description yet.'
                  : event.description,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            if (state.canManage && !event.isCancelled) ...[
              const SizedBox(height: 32),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                icon: state.isCancelling
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: const Text('Cancel this event'),
                onPressed: state.isCancelling
                    ? null
                    : () async {
                        final confirmed = await _confirm(
                          context,
                          title: 'Cancel this event?',
                          message:
                              'Registration closes for everyone. '
                              'This cannot be undone.',
                          action: 'Cancel event',
                        );
                        if (confirmed) cubit.cancelEvent();
                      },
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _placesText(CampusEvent event) {
    if (event.isUnlimited) return 'Unlimited · ${event.confirmedCount} going';
    if (event.isFull) {
      return 'Full (${event.capacity}) · new registrations join the waiting list';
    }
    return '${event.seatsLeft} of ${event.capacity} left';
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}
