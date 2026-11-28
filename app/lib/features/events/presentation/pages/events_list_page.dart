import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../settings/presentation/widgets/theme_menu_button.dart';
import '../bloc/events_bloc.dart';
import '../widgets/events_list_body.dart';
import '../widgets/week_carousel.dart';

/// Home: greeting, search, "This week" (swipeable cards) and every event.
/// The page only reports what the user does to the [EventsBloc] and draws
/// its state; it never calls the API (F2).
class EventsListPage extends StatefulWidget {
  const EventsListPage({super.key, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Injected so tests decide what "this week" is.
  final DateTime Function() _now;

  @override
  State<EventsListPage> createState() => _EventsListPageState();
}

class _EventsListPageState extends State<EventsListPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// "This week" + the title of the full list; hidden during a search or a
  /// filter (the user is looking for something precise).
  Widget? _header(BuildContext context, EventsState state) {
    if (state.isFiltered) return null;
    final week = eventsOfTheWeek(state.events, widget._now());
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (week.isNotEmpty) ...[
          WeekCarousel(
            events: week,
            onOpen: (event) =>
                context.push(AppRoutes.event(event.id), extra: event),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('All events', style: theme.textTheme.titleLarge),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _Header(),
            _SearchBar(controller: _search),
            Expanded(child: EventsListBody(headerBuilder: _header)),
          ],
        ),
      ),
    );
  }
}

/// Logo, theme switch and my avatar (opens Profile), then a greeting.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = switch (context.watch<AuthBloc>().state) {
      Authenticated(:final user) => user.name.trim(),
      _ => '',
    };
    final firstName = name.split(RegExp(r'\s+')).first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.s,
        AppSpacing.s,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Shrinks instead of overflowing (small phone, big text).
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppLogo(size: 32, direction: Axis.horizontal),
                  ),
                ),
              ),
              const ThemeMenuButton(),
              IconButton(
                tooltip: 'Profile',
                onPressed: () => context.go(AppRoutes.profile),
                icon: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.brandGradient,
                  ),
                  child: firstName.isEmpty
                      ? const AppIcon(
                          AppIcons.user,
                          size: 20,
                          color: AppColors.onGradient,
                        )
                      : Text(
                          firstName.characters.first.toUpperCase(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.onGradient,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          Text(
            firstName.isEmpty ? 'Hi there 👋' : 'Hi, $firstName 👋',
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            "What's on at campus?",
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<EventsBloc>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.l,
        AppSpacing.l,
        AppSpacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search events',
              prefixIcon: const Padding(
                padding: EdgeInsets.all(12),
                child: AppIcon(AppIcons.search),
              ),
              // Rebuilds only the clear button when the text changes.
              suffixIcon: ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const AppIcon(AppIcons.close),
                        onPressed: () {
                          controller.clear();
                          bloc.add(const EventsSearchChanged(''));
                        },
                      ),
              ),
            ),
            onChanged: (text) => bloc.add(EventsSearchChanged(text)),
          ),
          const SizedBox(height: AppSpacing.s),
          BlocSelector<EventsBloc, EventsState, bool>(
            selector: (state) => state.upcomingOnly,
            builder: (context, upcomingOnly) => FilterChip(
              avatar: const AppIcon(AppIcons.calendarDots, size: 18),
              label: const Text('Upcoming only'),
              selected: upcomingOnly,
              onSelected: (value) => bloc.add(EventsUpcomingToggled(value)),
            ),
          ),
        ],
      ),
    );
  }
}
