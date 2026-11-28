import 'package:bloc_test/bloc_test.dart';
import 'package:eventpass/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:eventpass/features/settings/domain/entities/theme_preference.dart';
import 'package:eventpass/features/settings/domain/repositories/settings_repository.dart';
import 'package:eventpass/features/settings/domain/usecases/settings_usecases.dart';
import 'package:eventpass/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockPrefs extends Mock implements SharedPreferencesAsync {}

void main() {
  setUpAll(() => registerFallbackValue(ThemePreference.system));

  group('ThemeCubit', () {
    late MockSettingsRepository repository;

    setUp(() {
      repository = MockSettingsRepository();
      when(
        () => repository.saveThemePreference(any()),
      ).thenAnswer((_) async {});
    });

    ThemeCubit build() => ThemeCubit(
      getPreference: GetThemePreference(repository),
      savePreference: SaveThemePreference(repository),
    );

    test('starts with the phone setting', () {
      expect(build().state, ThemePreference.system);
    });

    blocTest<ThemeCubit, ThemePreference>(
      'load: the saved choice',
      setUp: () => when(
        () => repository.loadThemePreference(),
      ).thenAnswer((_) async => ThemePreference.dark),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [ThemePreference.dark],
    );

    blocTest<ThemeCubit, ThemePreference>(
      'select: applied at once, then saved',
      build: build,
      act: (cubit) => cubit.select(ThemePreference.light),
      expect: () => [ThemePreference.light],
      verify: (_) => verify(
        () => repository.saveThemePreference(ThemePreference.light),
      ).called(1),
    );

    test('each choice maps to a Flutter ThemeMode', () {
      expect(ThemePreference.system.themeMode, ThemeMode.system);
      expect(ThemePreference.light.themeMode, ThemeMode.light);
      expect(ThemePreference.dark.themeMode, ThemeMode.dark);
    });
  });

  group('SettingsRepositoryImpl (shared_preferences)', () {
    late MockPrefs prefs;
    late SettingsRepositoryImpl repository;

    setUp(() {
      prefs = MockPrefs();
      repository = SettingsRepositoryImpl(prefs);
    });

    test('nothing saved: system', () async {
      when(() => prefs.getString(any())).thenAnswer((_) async => null);
      expect(await repository.loadThemePreference(), ThemePreference.system);
    });

    test('a saved choice is read back', () async {
      when(
        () => prefs.getString(SettingsRepositoryImpl.themeKey),
      ).thenAnswer((_) async => 'dark');
      expect(await repository.loadThemePreference(), ThemePreference.dark);
    });

    test('an unknown value or a storage error: system', () async {
      when(() => prefs.getString(any())).thenAnswer((_) async => 'pink');
      expect(await repository.loadThemePreference(), ThemePreference.system);

      when(() => prefs.getString(any())).thenThrow(Exception('locked'));
      expect(await repository.loadThemePreference(), ThemePreference.system);
    });

    test('save writes the name; a write error is swallowed', () async {
      when(() => prefs.setString(any(), any())).thenAnswer((_) async {});
      await repository.saveThemePreference(ThemePreference.light);
      verify(
        () => prefs.setString(SettingsRepositoryImpl.themeKey, 'light'),
      ).called(1);

      when(() => prefs.setString(any(), any())).thenThrow(Exception('full'));
      await repository.saveThemePreference(ThemePreference.dark);
    });
  });
}
