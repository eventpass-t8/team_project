import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/brand/app_brand.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/theme_preference.dart';
import '../cubit/theme_cubit.dart';

/// "Profile" tab: who is signed in, the look of the app, and sign out.
/// Only real things: no photo upload, no fake settings.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = switch (context.watch<AuthBloc>().state) {
      Authenticated(:final user) => user,
      _ => null,
    };
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.l,
          AppSpacing.s,
          AppSpacing.l,
          AppSpacing.l + bottom,
        ),
        children: [
          Center(child: _Avatar(name: user?.name ?? '')),
          const SizedBox(height: AppSpacing.m),
          Text(
            user?.name ?? 'Signed in',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          if (user != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              user.email,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Appearance', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.s),
          const _ThemeSelector(),
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error),
            ),
            icon: const AppIcon(AppIcons.signOut),
            label: const Text('Sign out'),
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: AppSpacing.xxl),
          const Center(child: AppLogo(size: 48)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppBrand.tagline,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Initials in a gradient ring (no profile photo in the API).
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.brandGradient,
      ),
      child: CircleAvatar(
        backgroundColor: theme.colorScheme.surface,
        child: initials(name).isEmpty
            ? AppIcon(AppIcons.user, size: 40, color: theme.colorScheme.primary)
            : Text(
                initials(name),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final current = context.watch<ThemeCubit>().state;
    return SegmentedButton<ThemePreference>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: ThemePreference.system,
          icon: AppIcon(AppIcons.phone),
          label: Text('System'),
        ),
        ButtonSegment(
          value: ThemePreference.light,
          icon: AppIcon(AppIcons.sun),
          label: Text('Light'),
        ),
        ButtonSegment(
          value: ThemePreference.dark,
          icon: AppIcon(AppIcons.moon),
          label: Text('Dark'),
        ),
      ],
      selected: {current},
      onSelectionChanged: (choice) =>
          context.read<ThemeCubit>().select(choice.single),
    );
  }
}
