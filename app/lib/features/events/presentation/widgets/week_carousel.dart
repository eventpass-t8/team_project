import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../domain/entities/campus_event.dart';
import 'event_card.dart';
import 'event_image.dart';

/// The events of the next 7 days among [events] (already loaded: no extra
/// request), soonest first; never cancelled ones. Pure, so it is tested
/// alone.
List<CampusEvent> eventsOfTheWeek(List<CampusEvent> events, DateTime now) {
  final end = now.add(const Duration(days: 7));
  return events
      .where((e) => !e.isCancelled && e.endsAt.isAfter(now))
      .where((e) => e.startsAt.isBefore(end))
      .toList()
    ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
}

/// "This week": big swipeable cards (picture on top, title, date and a
/// button below), dots under them, and a gentle auto-advance every 5 s
/// (off when the phone asks to remove animations).
class WeekCarousel extends StatefulWidget {
  const WeekCarousel({super.key, required this.events, required this.onOpen});

  final List<CampusEvent> events;
  final ValueChanged<CampusEvent> onOpen;

  @override
  State<WeekCarousel> createState() => _WeekCarouselState();
}

class _WeekCarouselState extends State<WeekCarousel> {
  static const _autoAdvance = Duration(seconds: 5);

  final _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  var _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartTimer();
  }

  @override
  void didUpdateWidget(WeekCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.events.length) _page = 0;
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion || widget.events.length < 2) return;
    _timer = Timer.periodic(_autoAdvance, (_) {
      if (!_controller.hasClients) return;
      final next = (_page + 1) % widget.events.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // no timer may outlive the page
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final events = widget.events;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, AppSpacing.m),
          child: Row(
            children: [
              const AppIcon(AppIcons.fire, gradient: true, filled: true),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  'This week',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              Text(
                events.length == 1 ? '1 event' : '${events.length} events',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 300,
          child: Listener(
            // A finger on the cards: the user drives, the timer restarts.
            onPointerDown: (_) => _restartTimer(),
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: events.length,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.m),
                child: _WeekCard(
                  event: events[index],
                  onOpen: () => widget.onOpen(events[index]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        _Dots(count: events.length, current: _page),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.event, required this.onOpen});

  final CampusEvent event;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.large),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: EventImage(event: event)),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.l,
                AppSpacing.m,
                AppSpacing.m,
                AppSpacing.m,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatEventDate(context, event.startsAt)}'
                          ' · ${event.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  // Scales down on a small phone with big text.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 44),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: onOpen,
                        child: const Text('See event'),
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

/// Where we are in the carousel: the current dot is long and in gradient.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    if (count < 2) return const SizedBox.shrink();
    final idle = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.25);
    return Semantics(
      container: true,
      label: 'Card ${current + 1} of $count',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.medium),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == current ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                gradient: i == current ? AppColors.brandGradient : null,
                color: i == current ? null : idle,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
