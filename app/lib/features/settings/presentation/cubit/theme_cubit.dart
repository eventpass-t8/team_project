import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/theme_preference.dart';
import '../../domain/usecases/settings_usecases.dart';

/// System / Light / Dark, for the whole app (one instance, like AuthBloc).
/// A Cubit: two simple actions, no transformer needed.
class ThemeCubit extends Cubit<ThemePreference> {
  ThemeCubit({required this._getPreference, required this._savePreference})
    : super(ThemePreference.system);

  final GetThemePreference _getPreference;
  final SaveThemePreference _savePreference;

  /// At start: the saved choice (the phone setting until it is read).
  Future<void> load() async {
    final saved = await _getPreference();
    if (!isClosed) emit(saved);
  }

  /// Applied at once, then saved (the user never waits for the disk).
  Future<void> select(ThemePreference preference) async {
    emit(preference);
    await _savePreference(preference);
  }
}

extension ThemePreferenceMode on ThemePreference {
  ThemeMode get themeMode => switch (this) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };
}
