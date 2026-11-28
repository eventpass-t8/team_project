import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/check_in/data/datasources/check_in_local_data_source.dart';
import '../../features/check_in/data/datasources/check_in_remote_data_source.dart';
import '../../features/check_in/data/repositories/check_in_repository_impl.dart';
import '../../features/check_in/domain/repositories/check_in_repository.dart';
import '../../features/check_in/domain/usecases/check_in_usecases.dart';
import '../../features/check_in/presentation/bloc/check_in_bloc.dart';
import '../../features/clubs/data/datasources/clubs_remote_data_source.dart';
import '../../features/clubs/data/repositories/clubs_repository_impl.dart';
import '../../features/clubs/domain/repositories/clubs_repository.dart';
import '../../features/clubs/domain/usecases/clubs_usecases.dart';
import '../../features/clubs/presentation/cubit/club_cubit.dart';
import '../../features/clubs/presentation/cubit/my_clubs_cubit.dart';
import '../../features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../../features/dashboard/domain/usecases/dashboard_usecases.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/events/data/datasources/events_local_data_source.dart';
import '../../features/events/data/datasources/events_remote_data_source.dart';
import '../../features/events/data/repositories/events_repository_impl.dart';
import '../../features/events/domain/repositories/events_repository.dart';
import '../../features/events/domain/usecases/events_usecases.dart';
import '../../features/events/presentation/bloc/events_bloc.dart';
import '../../features/events/presentation/cubit/event_detail_cubit.dart';
import '../../features/events/presentation/cubit/event_form_cubit.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/usecases/settings_usecases.dart';
import '../../features/settings/presentation/cubit/theme_cubit.dart';
import '../../features/splash/presentation/cubit/splash_cubit.dart';
import '../../features/tickets/data/datasources/ticket_qr_local_data_source.dart';
import '../../features/tickets/data/datasources/tickets_local_data_source.dart';
import '../../features/tickets/data/datasources/tickets_remote_data_source.dart';
import '../../features/tickets/data/repositories/tickets_repository_impl.dart';
import '../../features/tickets/domain/repositories/tickets_repository.dart';
import '../../features/tickets/domain/usecases/tickets_usecases.dart';
import '../../features/tickets/presentation/bloc/my_tickets_bloc.dart';
import '../../features/tickets/presentation/cubit/registration_cubit.dart';
import '../../features/tickets/presentation/cubit/ticket_qr_cubit.dart';
import '../config/app_config.dart';
import '../network/dio_client.dart';
import '../storage/token_storage.dart';

/// The service locator ("sl"). This file is the COMPOSITION ROOT (F4): the
/// only place that knows which concrete class implements which contract.
/// Other features (Members 2, 3, 4) add their registrations below, in a
/// section of their own; they receive `Dio` and `TokenStorage` from here.
final sl = GetIt.instance;

void configureDependencies() {
  // ---- Core ----
  sl.registerLazySingleton<TokenStorage>(
    () => SecureTokenStorage(const FlutterSecureStorage()),
  );
  sl.registerLazySingleton<Dio>(
    () => createDio(
      baseUrl: AppConfig.apiBaseUrl,
      tokenStorage: sl(),
      onSessionExpired: () => sl<AuthBloc>().add(const AuthSessionExpired()),
    ),
  );

  // ---- Auth feature ----
  sl.registerLazySingleton(() => AuthRemoteDataSource(sl()));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remote: sl(), tokenStorage: sl()),
  );
  sl.registerLazySingleton(() => LoginUser(sl()));
  sl.registerLazySingleton(() => RegisterUser(sl()));
  sl.registerLazySingleton(() => GetCurrentUser(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));
  // Singleton: one AuthBloc for the whole app (global state).
  sl.registerLazySingleton(
    () => AuthBloc(
      loginUser: sl(),
      registerUser: sl(),
      getCurrentUser: sl(),
      logoutUser: sl(),
    ),
  );

  // ---- Events feature (Member 3) ----
  sl.registerLazySingleton(() => SharedPreferencesAsync());

  // ---- Settings: theme System / Light / Dark (Member 3) ----
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetThemePreference(sl()));
  sl.registerLazySingleton(() => SaveThemePreference(sl()));
  // Singleton: one theme for the whole app (global state, like AuthBloc).
  sl.registerLazySingleton(
    () => ThemeCubit(getPreference: sl(), savePreference: sl()),
  );
  sl.registerLazySingleton(() => EventsRemoteDataSource(sl()));
  sl.registerLazySingleton(() => EventsLocalDataSource(sl()));
  sl.registerLazySingleton<EventsRepository>(
    () => EventsRepositoryImpl(remote: sl(), local: sl()),
  );
  sl.registerLazySingleton(() => GetEvents(sl()));
  sl.registerLazySingleton(() => GetCachedEvents(sl()));
  // Splash: sentences, next event from the device cache (no network).
  sl.registerFactory(() => SplashCubit(getCachedEvents: sl()));
  sl.registerLazySingleton(() => GetEvent(sl()));
  sl.registerLazySingleton(() => CreateEvent(sl()));
  sl.registerLazySingleton(() => UpdateEvent(sl()));
  sl.registerLazySingleton(() => CancelEvent(sl()));
  // Factories: a new bloc/cubit each time a screen opens (page-scoped).
  // param1 = optional club id: sl<EventsBloc>() for all events,
  // sl<EventsBloc>(param1: clubId) for the events of one club.
  sl.registerFactoryParam<EventsBloc, String?, void>(
    (clubId, _) =>
        EventsBloc(getEvents: sl(), getCachedEvents: sl(), clubId: clubId),
  );
  sl.registerFactory(
    () => EventDetailCubit(getEvent: sl(), getClub: sl(), cancelEvent: sl()),
  );
  sl.registerFactory(
    () => EventFormCubit(getEvent: sl(), createEvent: sl(), updateEvent: sl()),
  );

  // ---- Clubs (read only; the clubs API is Member 1's) ----
  sl.registerLazySingleton(() => ClubsRemoteDataSource(sl()));
  sl.registerLazySingleton<ClubsRepository>(() => ClubsRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetMyClubs(sl()));
  sl.registerLazySingleton(() => GetClub(sl()));
  sl.registerFactory(() => MyClubsCubit(sl()));
  sl.registerFactory(() => ClubCubit(sl()));

  // ---- Tickets: registration and "my tickets" (Member 3 screens) ----
  sl.registerLazySingleton(() => TicketsRemoteDataSource(sl()));
  sl.registerLazySingleton(
    () => TicketQrLocalDataSource(const FlutterSecureStorage()),
  );
  sl.registerLazySingleton(
    () => TicketsLocalDataSource(const FlutterSecureStorage()),
  );
  sl.registerLazySingleton<TicketsRepository>(
    () => TicketsRepositoryImpl(
      tickets: sl(),
      events: sl(),
      qrCache: sl(),
      ticketsCache: sl(),
      // The saved copy of "My tickets" belongs to the signed-in user.
      currentUserId: () => switch (sl<AuthBloc>().state) {
        Authenticated(:final user) => user.id,
        _ => null,
      },
    ),
  );
  sl.registerLazySingleton(() => RegisterForEvent(sl()));
  sl.registerLazySingleton(() => GetMyTickets(sl()));
  sl.registerLazySingleton(() => GetCachedMyTickets(sl()));
  sl.registerLazySingleton(() => FindMyTicketForEvent(sl()));
  sl.registerLazySingleton(() => CancelTicket(sl()));
  sl.registerLazySingleton(() => GetTicketQr(sl()));
  sl.registerFactory(() => RegistrationCubit(sl(), sl()));
  sl.registerFactory(() => TicketQrCubit(sl()));
  sl.registerFactory(
    () => MyTicketsBloc(
      getMyTickets: sl(),
      getCachedMyTickets: sl(),
      cancelTicket: sl(),
    ),
  );

  // ---- Organizer dashboard ----
  sl.registerLazySingleton(() => DashboardRemoteDataSource(sl()));
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetEventDashboard(sl()));
  sl.registerFactory(() => DashboardCubit(sl()));

  // ---- Check-in feature (Member 4) ----
  // Reuses the shared Dio (Bearer token / silent refresh) and the same
  // SharedPreferencesAsync instance registered by the events feature.
  sl.registerLazySingleton(() => CheckInRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton(
    () => CheckInLocalDataSource(sl<SharedPreferencesAsync>()),
  );
  sl.registerLazySingleton<CheckInRepository>(
    () => CheckInRepositoryImpl(remote: sl(), local: sl()),
  );
  sl.registerLazySingleton(() => EnqueueCheckIn(sl()));
  sl.registerLazySingleton(() => SyncCheckInOutbox(sl()));
  sl.registerLazySingleton(() => WatchCheckInOutbox(sl()));
  sl.registerLazySingleton(() => ClearSyncedCheckIns(sl()));
  // Factory: a new CheckInBloc each time the scanner screen opens.
  sl.registerFactory(
    () => CheckInBloc(
      enqueueCheckIn: sl(),
      syncCheckInOutbox: sl(),
      watchCheckInOutbox: sl(),
    ),
  );
}
