import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/cubit/registration_cubit.dart';
import '../../domain/entities/campus_event.dart';
import '../cubit/event_detail_cubit.dart';
import '../widgets/event_card.dart';
import '../widgets/event_extra_info.dart';
import '../widgets/event_image.dart';
import '../../../../core/widgets/app_icon.dart';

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
    final canAct = !event.isCancelled;

    return Scaffold(
      // The picture goes under the app bar (round buttons stay readable).
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        foregroundColor: AppColors.onGradient,
        leading: Navigator.of(context).canPop()
            ? const Padding(
                padding: EdgeInsets.all(6),
                child: _RoundAction(child: BackButton()),
              )
            : null,
        actions: [
          if (state.canScan && canAct)
            _RoundAction(
              child: IconButton(
                tooltip: 'Scan tickets',
                icon: const AppIcon(AppIcons.scan),
                onPressed: () => context.push(
                  AppRoutes.checkIn(event.id),
                  extra: event.title,
                ),
              ),
            ),
          if (state.canManage && canAct) ...[
            _RoundAction(
              child: IconButton(
                tooltip: 'Dashboard',
                icon: const AppIcon(AppIcons.chart),
                onPressed: () => context.push(AppRoutes.dashboard(event.id)),
              ),
            ),
            _RoundAction(
              child: IconButton(
                tooltip: 'Edit event',
                icon: const AppIcon(AppIcons.edit),
                onPressed: () async {
                  final saved = await context.push<bool>(
                    AppRoutes.editEvent(event.id),
                  );
                  if (saved == true && !cubit.isClosed) cubit.load(event.id);
                },
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.s),
        ],
      ),
      // Main action fixed at the bottom, always reachable.
      bottomNavigationBar: _BottomAction(state: state),
      body: RefreshIndicator(
        onRefresh: cubit.refresh,
        // Not a lazy list: everything is built (short page, and tests and
        // screen readers can reach every part).
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cover(event: event),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l,
                  AppSpacing.s,
                  AppSpacing.l,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.isRefreshing) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: AppSpacing.m),
                    ],
                    if (state.refreshFailure case final failure?)
                      Card(
                        child: ListTile(
                          leading: const AppIcon(AppIcons.offline),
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
                          leading: AppIcon(AppIcons.calendarX),
                          title: Text('This event was cancelled'),
                          subtitle: Text('Registration is closed.'),
                        ),
                      ),
                    if (state.club != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s),
                        child: Text(
                          'by ${state.club!.name}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    EventCategoryChip(event: event),
                    const SizedBox(height: AppSpacing.s),
                    _Info(
                      icon: AppIcons.start,
                      label: 'Starts',
                      value: formatEventDate(context, event.startsAt),
                    ),
                    _Info(
                      icon: AppIcons.end,
                      label: 'Ends',
                      value: formatEventDate(context, event.endsAt),
                    ),
                    _Info(
                      icon: AppIcons.mapPin,
                      label: 'Where',
                      value: event.location,
                    ),
                    _Info(
                      icon: AppIcons.seats,
                      label: 'Places',
                      value: _placesText(event),
                    ),
                    // The poster, if any, is already the cover picture.
                    EventExtraInfo(event: event),
                    const SizedBox(height: AppSpacing.l),
                    Text('About', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      event.description.isEmpty
                          ? 'No description yet.'
                          : event.description,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (state.canManage && canAct) ...[
                      const SizedBox(height: AppSpacing.xxl),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          side: BorderSide(color: theme.colorScheme.error),
                        ),
                        icon: state.isCancelling
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const AppIcon(AppIcons.cancel),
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
            ],
          ),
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

/// The big picture, fading into the page, with the title on it.
class _Cover extends StatelessWidget {
  const _Cover({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fadeTo = theme.colorScheme.surfaceContainerLowest;
    return SizedBox(
      height: 320,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: EventCard.heroTag(event.id),
            child: EventImage(event: event),
          ),
          // Dark at the top (round buttons), fading into the page at the
          // bottom: the title is always readable, in both themes.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.35, 0.75, 1],
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                  fadeTo.withValues(alpha: 0.75),
                  fadeTo,
                ],
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.l,
            right: AppSpacing.l,
            bottom: AppSpacing.s,
            child: Text(
              event.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round, dark, frosted background for app bar buttons over a photo.
class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.4),
        ),
        child: IconTheme.merge(
          data: const IconThemeData(color: AppColors.onGradient),
          child: child,
        ),
      ),
    );
  }
}

/// Fixed at the bottom: Register (gradient), my ticket, or why not.
class _BottomAction extends StatelessWidget {
  const _BottomAction({required this.state});

  final EventDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final event = state.event;
    final Widget child;
    if (event.isCancelled) {
      return const SizedBox.shrink(); // the cancelled card says it all
    } else if (state.isOver) {
      child = const Card(
        child: ListTile(
          leading: AppIcon(AppIcons.calendarCheck),
          title: Text('This event is over'),
          subtitle: Text('Registration is closed.'),
        ),
      );
    } else {
      child = _RegisterSection(event: event);
    }
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.s,
        AppSpacing.l,
        AppSpacing.l,
      ),
      child: child,
    );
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
        return GradientButton(
          isLoading: submitting,
          icon: const AppIcon(AppIcons.register),
          label: event.isFull ? 'Join the waiting list' : 'Register',
          onPressed: () => context.read<RegistrationCubit>().register(event.id),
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
            AppIcons.check,
            'You are registered',
            'Your ticket is in "My tickets".',
            colors.primaryContainer,
          )
        : (
            AppIcons.hourglass,
            'You are on the waiting list',
            'Position ${ticket.waitlistPosition ?? '-'}. You get a place '
                'automatically when one is freed.',
            colors.tertiaryContainer,
          );
    return Card(
      color: color,
      child: ListTile(
        leading: AppIcon(icon),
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

  final AppIconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      child: Row(
        children: [
          IconBubble(icon),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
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
