import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/check_in/presentation/bloc/check_in_bloc.dart';
import '../../features/check_in/presentation/pages/check_in_scan_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/clubs/presentation/cubit/club_cubit.dart';
import '../../features/clubs/presentation/cubit/my_clubs_cubit.dart';
import '../../features/clubs/presentation/pages/club_events_page.dart';
import '../../features/clubs/presentation/pages/my_clubs_page.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/events/domain/entities/campus_event.dart';
import '../../features/events/presentation/bloc/events_bloc.dart';
import '../../features/events/presentation/cubit/event_detail_cubit.dart';
import '../../features/events/presentation/cubit/event_form_cubit.dart';
import '../../features/events/presentation/pages/event_detail_page.dart';
import '../../features/events/presentation/pages/event_form_page.dart';
import '../../features/events/presentation/pages/events_list_page.dart';
import '../../features/tickets/presentation/bloc/my_tickets_bloc.dart';
import '../../features/settings/presentation/pages/profile_page.dart';
import '../../features/splash/presentation/cubit/splash_cubit.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/tickets/domain/entities/ticket.dart';
import '../../features/tickets/presentation/cubit/registration_cubit.dart';
import '../../features/tickets/presentation/cubit/ticket_qr_cubit.dart';
import '../../features/tickets/presentation/pages/my_tickets_page.dart';
import '../../features/tickets/presentation/pages/ticket_qr_page.dart';
import '../di/injection.dart';
import 'home_shell.dart';
import 'routes.dart';
import 'splash_gate.dart';

export 'routes.dart';

/// The route guard (F5): ONE pure function decides who can see what.
/// Pure so it can be unit-tested without widgets (test/core/router).
/// [splashFinished]: the splash stays until its minimum time is over (or it
/// was tapped), whatever the session; then the usual rules apply.
String? authRedirect(
  AuthState state,
  String location, {
  bool splashFinished = true,
}) {
  if (location == AppRoutes.splash && !splashFinished) return null;
  final onAuthPage =
      location == AppRoutes.login || location == AppRoutes.register;
  return switch (state) {
    AuthInitial() => location == AppRoutes.splash ? null : AppRoutes.splash,
    Authenticated() when onAuthPage || location == AppRoutes.splash =>
      AppRoutes.home,
    Unauthenticated() when !onAuthPage => AppRoutes.login,
    _ => null, // stay where you are (e.g. AuthLoading on the login page)
  };
}

/// Map of the app:
///
///   /splash, /login, /register                     (signed out)
///   HomeShell (bottom bar)
///     /home     events list       (EventsBloc)
///     /tickets  my tickets        (MyTicketsBloc)
///     /clubs    my clubs          (MyClubsCubit)
///     /profile  me, theme, sign out (ThemeCubit, AuthBloc)
///   pushed on top of the tabs
///     /events/:eventId            details + register (EventDetailCubit, RegistrationCubit)
///     /events/:eventId/edit       edit form          (EventFormCubit)
///     /events/:eventId/dashboard  organizer figures  (DashboardCubit)
///     /tickets/:ticketId/qr       QR code to show    (TicketQrCubit)
///     /clubs/:clubId              club + its events  (ClubCubit, EventsBloc)
///     /clubs/:clubId/new-event    create form        (EventFormCubit)
///     /events/:eventId/check-in   QR scanner         (CheckInBloc, Member 4)
///
/// Every bloc/cubit is page-scoped: created by its route, closed with it.
GoRouter createRouter(AuthBloc authBloc, {SplashGate? splashGate}) {
  final gate = splashGate ?? SplashGate(finished: true);
  return GoRouter(
    initialLocation: AppRoutes.splash,
    // Re-run `redirect` when the auth state changes AND when the splash
    // minimum time is over.
    refreshListenable: Listenable.merge([
      _StreamListenable(authBloc.stream),
      gate,
    ]),
    redirect: (context, state) => authRedirect(
      authBloc.state,
      state.matchedLocation,
      splashFinished: gate.finished,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<SplashCubit>(),
          child: SplashPage(gate: gate),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            HomeShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => BlocProvider(
              create: (_) => sl<EventsBloc>()..add(const EventsStarted()),
              child: const EventsListPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.tickets,
            builder: (context, state) => BlocProvider(
              create: (_) => sl<MyTicketsBloc>()..add(const MyTicketsStarted()),
              child: const MyTicketsPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.clubs,
            builder: (context, state) => BlocProvider(
              create: (_) => sl<MyClubsCubit>()..load(),
              child: const MyClubsPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfilePage(),
          ),
        ],
      ),
      GoRoute(
        path: '/tickets/:ticketId/qr',
        builder: (context, state) {
          final ticketId = state.pathParameters['ticketId']!;
          return BlocProvider(
            create: (_) => sl<TicketQrCubit>()..load(ticketId),
            child: TicketQrPage(
              ticketId: ticketId,
              ticket: state.extra is Ticket ? state.extra! as Ticket : null,
              holderName: switch (authBloc.state) {
                Authenticated(:final user) => user.name,
                _ => null,
              },
            ),
          );
        },
      ),
      GoRoute(
        path: '/events/:eventId',
        builder: (context, state) {
          final eventId = state.pathParameters['eventId']!;
          return MultiBlocProvider(
            providers: [
              BlocProvider(
                // The event of the list (if any) is shown at once, then
                // refreshed: the page opens even offline.
                create: (_) => sl<EventDetailCubit>()
                  ..load(
                    eventId,
                    initial: state.extra is CampusEvent
                        ? state.extra! as CampusEvent
                        : null,
                  ),
              ),
              BlocProvider(
                create: (_) => sl<RegistrationCubit>()..checkExisting(eventId),
              ),
            ],
            child: EventDetailPage(eventId: eventId),
          );
        },
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) {
              final eventId = state.pathParameters['eventId']!;
              return BlocProvider(
                create: (_) => sl<EventFormCubit>()..startEdit(eventId),
                child: EventFormPage(eventId: eventId),
              );
            },
          ),
          // Member 4: QR scanner + offline outbox, for this event.
          GoRoute(
            path: 'check-in',
            builder: (context, state) {
              final eventId = state.pathParameters['eventId']!;
              return BlocProvider(
                create: (_) => sl<CheckInBloc>()..add(const CheckInStarted()),
                child: CheckInScanPage(
                  eventId: eventId,
                  eventTitle: state.extra is String
                      ? state.extra! as String
                      : null,
                ),
              );
            },
          ),
          GoRoute(
            path: 'dashboard',
            builder: (context, state) {
              final eventId = state.pathParameters['eventId']!;
              return BlocProvider(
                create: (_) => sl<DashboardCubit>()..load(eventId),
                child: DashboardPage(eventId: eventId),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/clubs/:clubId',
        builder: (context, state) {
          final clubId = state.pathParameters['clubId']!;
          return MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => sl<ClubCubit>()..load(clubId)),
              BlocProvider(
                create: (_) =>
                    sl<EventsBloc>(param1: clubId)..add(const EventsStarted()),
              ),
            ],
            child: ClubEventsPage(clubId: clubId),
          );
        },
        routes: [
          GoRoute(
            path: 'new-event',
            builder: (context, state) {
              final clubId = state.pathParameters['clubId']!;
              return BlocProvider(
                create: (_) => sl<EventFormCubit>()..startCreate(clubId),
                child: const EventFormPage(),
              );
            },
          ),
        ],
      ),
    ],
  );
}

/// Adapts a Stream (the bloc) to a Listenable (what go_router expects).
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
