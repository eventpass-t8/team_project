import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/cubit/registration_cubit.dart';
import '../../domain/entities/campus_event.dart';
import '../cubit/event_detail_cubit.dart';
import '../widgets/event_card.dart';
import '../widgets/event_extra_info.dart';

/// Everything about one event, the "Register" button, the door scanner for
/// organizers and staff of its club, and the organizer actions (edit,
/// dashboard, cancel).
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
          if (state.canScan && !event.isCancelled)
            IconButton(
              tooltip: 'Scan tickets',
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () =>
                  context.push(AppRoutes.checkIn(event.id), extra: event.title),
            ),
          if (state.canManage && !event.isCancelled) ...[
            IconButton(
              tooltip: 'Dashboard',
              icon: const Icon(Icons.insights),
              onPressed: () => context.push(AppRoutes.dashboard(event.id)),
            ),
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
        onRefresh: cubit.refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (state.isRefreshing) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            if (state.refreshFailure case final failure?)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_off),
                  title: const Text('Could not refresh this event'),
                  subtitle: Text(
                    '${failure.message} The details shown may be out of date.',
                  ),
                  trailing: TextButton(
                    onPressed: cubit.refresh,
                    child: const Text('Retry'),
                  ),
                ),
              ),
            if (event.isCancelled)
              Card(
                color: theme.colorScheme.errorContainer,
                child: const ListTile(
                  leading: Icon(Icons.event_busy),
                  title: Text('This event was cancelled'),
                  subtitle: Text('Registration is closed.'),
                ),
              ),
            // Optional parts (proposed to Member 2): hidden while absent.
            EventPoster(event: event),
            EventCategoryChip(event: event),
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
            EventExtraInfo(event: event),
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
            if (!event.isCancelled && state.isOver)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.event_available),
                  title: Text('This event is over'),
                  subtitle: Text('Registration is closed.'),
                ),
              ),
            if (!event.isCancelled && !state.isOver)
              _RegisterSection(event: event),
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

/// "Register" and the answer of the server (confirmed or waiting list).
class _RegisterSection extends StatelessWidget {
  const _RegisterSection({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegistrationCubit, RegistrationState>(
      listener: (context, state) {
        switch (state) {
          case RegistrationFailed(:final failure):
            _snack(context, failure.message);
          case RegistrationDone():
            // A place was just taken: reload the places left, without a
            // spinner (the ticket is already on screen).
            context.read<EventDetailCubit>().refresh();
          default:
        }
      },
      // Only after a registration by the user, not when the page finds an
      // existing ticket on opening (nothing changed then).
      listenWhen: (previous, current) =>
          current is RegistrationFailed ||
          (previous is RegistrationSubmitting && current is RegistrationDone),
      builder: (context, state) {
        if (state is RegistrationDone) {
          return _TicketResult(ticket: state.ticket);
        }
        final submitting = state is RegistrationSubmitting;
        return FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: submitting
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.how_to_reg),
          label: Text(event.isFull ? 'Join the waiting list' : 'Register'),
          onPressed: submitting
              ? null
              : () => context.read<RegistrationCubit>().register(event.id),
        );
      },
    );
  }
}

class _TicketResult extends StatelessWidget {
  const _TicketResult({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, title, subtitle, color) = ticket.isConfirmed
        ? (
            Icons.check_circle,
            'You are registered',
            'Your ticket is in "My tickets".',
            colors.primaryContainer,
          )
        : (
            Icons.hourglass_top,
            'You are on the waiting list',
            'Position ${ticket.waitlistPosition ?? '-'}. You get a place '
                'automatically when one is freed.',
            colors.tertiaryContainer,
          );
    return Card(
      color: color,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: TextButton(
          onPressed: () => context.go(AppRoutes.tickets),
          child: const Text('My tickets'),
        ),
      ),
    );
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
