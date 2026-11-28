import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/theme_preference.dart';
import '../../domain/repositories/settings_repository.dart';

/// The theme choice is not secret: shared_preferences is enough.
class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._prefs);

  /// Bump the version if the stored value changes meaning.
  static const themeKey = 'settings.theme.v1';

  final SharedPreferencesAsync _prefs;

  @override
  Future<ThemePreference> loadThemePreference() async {
    try {
      final saved = await _prefs.getString(themeKey);
      return ThemePreference.values.asNameMap()[saved] ??
          ThemePreference.system;
    } catch (_) {
      return ThemePreference.system; // unreadable storage: default look
    }
  }

  @override
  Future<void> saveThemePreference(ThemePreference preference) async {
    try {
      await _prefs.setString(themeKey, preference.name);
    } catch (_) {}
  }
}
