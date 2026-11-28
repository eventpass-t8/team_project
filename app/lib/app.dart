import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/brand/app_brand.dart';
import 'core/router/app_router.dart';
import 'core/router/splash_gate.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/settings/presentation/cubit/theme_cubit.dart';

class EventPassApp extends StatefulWidget {
  const EventPassApp({super.key});

  @override
  State<EventPassApp> createState() => _EventPassAppState();
}

class _EventPassAppState extends State<EventPassApp> {
  // Created once: rebuilding the router would reset the navigation.
  final _splashGate = SplashGate();
  late final _router = createRouter(
    context.read<AuthBloc>(),
    splashGate: _splashGate,
  );

  @override
  void dispose() {
    _router.dispose();
    _splashGate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // System / Light / Dark: chosen on the home page (ThemeCubit).
    final themeMode = context.watch<ThemeCubit>().state.themeMode;
    return MaterialApp.router(
      title: AppBrand.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}

/// Shown instead of the app when it was built without API_BASE_URL (F13):
/// fail visibly rather than calling a guessed address.
class MissingConfigurationApp extends StatelessWidget {
  const MissingConfigurationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppBrand.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'API_BASE_URL is not set.\n\nStart the app with\n'
              'flutter run --dart-define=API_BASE_URL=<api url>/api/v1',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
