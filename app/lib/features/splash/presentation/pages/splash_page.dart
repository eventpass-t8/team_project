import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/brand/app_brand.dart';
import '../../../../core/router/splash_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../cubit/splash_cubit.dart';

/// Brand screen while the session is checked: logo, a small spinner and a
/// random sentence that changes every 1.5 s. Leaves after [minDuration] (or
/// a tap) AND once the session is known. No timer survives the page.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    required this.gate,
    this.minDuration = const Duration(milliseconds: 2500),
    this.rotateEvery = const Duration(milliseconds: 1500),
    this.languageCode,
  });

  final SplashGate gate;
  final Duration minDuration;
  final Duration rotateEvery;

  /// For tests; `null` = the language of the phone.
  final String? languageCode;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _rotate;
  Timer? _minimum;
  var _eventRequested = false;

  @override
  void initState() {
    super.initState();
    final language =
        widget.languageCode ?? PlatformDispatcher.instance.locale.languageCode;
    context.read<SplashCubit>().start(french: language == 'fr');
    _rotate = Timer.periodic(
      widget.rotateEvery,
      (_) => context.read<SplashCubit>().rotate(),
    );
    _minimum = Timer(widget.minDuration, widget.gate.finish);
  }

  @override
  void dispose() {
    _rotate?.cancel();
    _minimum?.cancel();
    super.dispose();
  }

  void _maybeLoadEvent(AuthState state) {
    if (_eventRequested || state is! Authenticated) return;
    _eventRequested = true;
    context.read<SplashCubit>().onAuthenticated();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    _maybeLoadEvent(context.watch<AuthBloc>().state);
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.gate.finish, // tap to skip the minimum time
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(
                      size: 120,
                      showName: false,
                      asset: AppBrand.logoOnDarkAsset,
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Text(
                      AppBrand.name,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.onGradient,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      height: 56,
                      child: BlocBuilder<SplashCubit, SplashState>(
                        builder: (context, state) => AnimatedSwitcher(
                          duration: AppMotion.of(context, AppMotion.long),
                          child: Text(
                            state.message,
                            key: ValueKey(state.message),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.onGradient,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.onGradient,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
