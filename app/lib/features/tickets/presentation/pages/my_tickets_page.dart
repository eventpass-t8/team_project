import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../events/presentation/widgets/event_card.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/my_tickets_bloc.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion.dart';
import '../../../events/presentation/widgets/event_image.dart';

/// "My tickets" tab: my registrations, their status, and cancellation.
class MyTicketsPage extends StatelessWidget {
  const MyTicketsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MyTicketsBloc>();
    return Scaffold(
      appBar: AppBar(title: const Text('My tickets')),
      body: BlocConsumer<MyTicketsBloc, MyTicketsState>(
        // Rollback of the optimistic cancellation: say why.
        listenWhen: (previous, current) =>
            current.cancelFailure != null &&
            current.cancelFailure != previous.cancelFailure,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Could not cancel: ${state.cancelFailure!.message}',
                ),
              ),
            );
        },
        builder: (context, state) => switch (state) {
          MyTicketsState(status: MyTicketsStatus.loading, tickets: []) =>
            const LoadingView(),
          MyTicketsState(status: MyTicketsStatus.failure, :final failure) =>
            ErrorView(
              message: failure?.message ?? 'Could not load your tickets.',
              onRetry: () => bloc.add(const MyTicketsRefreshed()),
            ),
          MyTicketsState(tickets: []) => EmptyView(
            icon: AppIcons.ticket,
            title: 'No tickets yet',
            message: 'Register to an event and your ticket appears here.',
          ),
          _ => _TicketsList(state: state),
        },
      ),
    );
  }
}

class _TicketsList extends StatelessWidget {
  const _TicketsList({required this.state});

  final MyTicketsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MyTicketsBloc>();
    return Column(
      children: [
        if (state.status == MyTicketsStatus.loading)
          const LinearProgressIndicator(),
        if (state.cachedAt != null)
          _OfflineBanner(
            savedAt: state.cachedAt!,
            stillLoading: state.status == MyTicketsStatus.loading,
            onRetry: () => bloc.add(const MyTicketsRefreshed()),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () {
              bloc.add(const MyTicketsRefreshed());
              return bloc.stream.firstWhere(
                (s) => s.status != MyTicketsStatus.loading,
              );
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter < 300) {
                  bloc.add(const MyTicketsNextPageRequested());
                }
                return false;
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: state.tickets.length + (state.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == state.tickets.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final ticket = state.tickets[index];
                  return _TicketCard(
                    ticket: ticket,
                    pending: state.pendingCancelIds.contains(ticket.id),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({
    required this.savedAt,
    required this.stillLoading,
    required this.onRetry,
  });

  final DateTime savedAt;
  final bool stillLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(savedAt));
    final day = localizations.formatShortDate(savedAt);
    return MaterialBanner(
      leading: const AppIcon(AppIcons.offline),
      content: Text(
        'Offline. Showing your tickets saved on $day at $time. '
        'Saved QR codes still open.',
      ),
      actions: [
        TextButton(
          onPressed: stillLoading ? null : onRetry,
          child: const Text('Retry'),
        ),
      ],
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.pending});

  final Ticket ticket;

  /// Shown as cancelled, server answer not received yet.
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = ticket.event;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: Pressable(
        onTap: () =>
            context.push(AppRoutes.event(ticket.eventId), extra: ticket.event),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (event != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: SizedBox.square(
                        dimension: 64,
                        child: EventImage(event: event),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.m),
                  ],
                  Expanded(
                    child: Text(
                      event?.title ?? 'Event',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TicketStatusChip(ticket: ticket),
                ],
              ),
              if (event != null) ...[
                const SizedBox(height: 6),
                Text(
                  '${formatEventDate(context, event.startsAt)} · ${event.location}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (ticket.isWaitlisted) ...[
                const SizedBox(height: 6),
                Text(
                  'Waiting list position: ${ticket.waitlistPosition ?? '-'}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (ticket.canCancel || pending) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (ticket.isConfirmed && !ticket.isCheckedIn && !pending)
                      FilledButton.tonalIcon(
                        icon: const AppIcon(AppIcons.qrCode),
                        label: const Text('Show QR code'),
                        onPressed: () => context.push(
                          AppRoutes.ticketQr(ticket.id),
                          extra: ticket,
                        ),
                      ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      icon: pending
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const AppIcon(AppIcons.cancel),
                      label: Text(pending ? 'Cancelling…' : 'Cancel'),
                      onPressed: pending
                          ? null
                          : () => _confirmCancel(context, ticket),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, Ticket ticket) async {
    final bloc = context.read<MyTicketsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel your registration?'),
        content: Text(
          ticket.isConfirmed
              ? 'Your place goes to the first person on the waiting list.'
              : 'You leave the waiting list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel registration'),
          ),
        ],
      ),
    );
    if (confirmed == true) bloc.add(MyTicketCancelRequested(ticket.id));
  }
}

/// Status in words and colour (colour alone is not accessible).
class TicketStatusChip extends StatelessWidget {
  const TicketStatusChip({super.key, required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (ticket) {
      Ticket(isCheckedIn: true) => (
        'Checked in',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      Ticket(isConfirmed: true) => (
        'Confirmed',
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      Ticket(isWaitlisted: true) => (
        'Waiting list',
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      _ => (
        'Cancelled',
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}
