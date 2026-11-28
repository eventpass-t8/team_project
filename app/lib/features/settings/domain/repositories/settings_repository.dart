import '../entities/theme_preference.dart';

abstract interface class SettingsRepository {
  /// The saved choice, or [ThemePreference.system] if none (never fails).
  Future<ThemePreference> loadThemePreference();

  /// Best effort: a choice that cannot be saved is still applied.
  Future<void> saveThemePreference(ThemePreference preference);
}
