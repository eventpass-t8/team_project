import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/settings/presentation/cubit/theme_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.isConfigured) {
    runApp(const MissingConfigurationApp());
    return;
  }

  configureDependencies();
  Bloc.observer = const AppBlocObserver();

  runApp(
    // AuthBloc and ThemeCubit sit above the whole app: every page reads them.
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
        ),
        BlocProvider<ThemeCubit>(create: (_) => sl<ThemeCubit>()..load()),
      ],
      child: const EventPassApp(),
    ),
  );
}
