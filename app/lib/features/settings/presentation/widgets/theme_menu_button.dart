import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/theme_preference.dart';
import '../cubit/theme_cubit.dart';
import '../../../../core/widgets/app_icon.dart';

/// "Theme" menu of the home page: System, Light or Dark.
class ThemeMenuButton extends StatelessWidget {
  const ThemeMenuButton({super.key});

  static const _labels = {
    ThemePreference.system: 'System',
    ThemePreference.light: 'Light',
    ThemePreference.dark: 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    final current = context.watch<ThemeCubit>().state;
    return PopupMenuButton<ThemePreference>(
      tooltip: 'Theme',
      icon: const AppIcon(AppIcons.theme),
      initialValue: current,
      onSelected: context.read<ThemeCubit>().select,
      itemBuilder: (context) => [
        for (final preference in ThemePreference.values)
          CheckedPopupMenuItem(
            value: preference,
            checked: preference == current,
            child: Text(_labels[preference]!),
          ),
      ],
    );
  }
}
