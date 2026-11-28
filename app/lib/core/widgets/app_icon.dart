import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// One Phosphor icon (MIT, official SVG files in assets/icons, not redrawn).
class AppIconData {
  const AppIconData(this.name);

  /// File name in assets/icons/regular and assets/icons/fill.
  final String name;

  String get regularAsset => 'assets/icons/regular/$name.svg';
  String get fillAsset => 'assets/icons/fill/$name.svg';
}

/// Every icon of the app, in one place (Phosphor names).
abstract final class AppIcons {
  // Navigation
  static const home = AppIconData('house');
  static const ticket = AppIconData('ticket');
  static const clubs = AppIconData('users-three');
  static const profile = AppIconData('user-circle');
  static const back = AppIconData('arrow-left');
  static const chevronRight = AppIconData('caret-right');
  // Events
  static const calendar = AppIconData('calendar-blank');
  static const calendarDots = AppIconData('calendar-dots');
  static const calendarCheck = AppIconData('calendar-check');
  static const calendarX = AppIconData('calendar-x');
  static const clock = AppIconData('clock');
  static const start = AppIconData('play-circle');
  static const end = AppIconData('stop-circle');
  static const mapPin = AppIconData('map-pin');
  static const seats = AppIconData('armchair');
  static const people = AppIconData('users');
  static const tShirt = AppIconData('t-shirt');
  static const microphone = AppIconData('microphone-stage');
  static const tag = AppIconData('tag');
  static const sparkle = AppIconData('sparkle');
  static const fire = AppIconData('fire');
  // Actions
  static const search = AppIconData('magnifying-glass');
  static const searchOff = AppIconData('magnifying-glass-minus');
  static const close = AppIconData('x');
  static const plus = AppIconData('plus');
  static const edit = AppIconData('pencil-simple');
  static const refresh = AppIconData('arrow-clockwise');
  static const sync = AppIconData('arrows-clockwise');
  static const signOut = AppIconData('sign-out');
  static const register = AppIconData('user-check');
  static const cancel = AppIconData('x-circle');
  static const chart = AppIconData('chart-bar');
  static const scan = AppIconData('scan');
  static const qrCode = AppIconData('qr-code');
  // States
  static const offline = AppIconData('cloud-slash');
  static const warning = AppIconData('warning');
  static const error = AppIconData('warning-circle');
  static const check = AppIconData('check-circle');
  static const hourglass = AppIconData('hourglass-high');
  static const empty = AppIconData('tray');
  // Settings and account
  static const theme = AppIconData('circle-half');
  static const sun = AppIconData('sun');
  static const moon = AppIconData('moon');
  static const phone = AppIconData('device-mobile');
  static const eye = AppIconData('eye');
  static const eyeSlash = AppIconData('eye-slash');
  static const email = AppIconData('envelope-simple');
  static const lock = AppIconData('lock-simple');
  static const user = AppIconData('user');

  static const all = [
    home,
    ticket,
    clubs,
    profile,
    back,
    chevronRight,
    calendar,
    calendarDots,
    calendarCheck,
    calendarX,
    clock,
    start,
    end,
    mapPin,
    seats,
    people,
    tShirt,
    microphone,
    tag,
    sparkle,
    fire,
    search,
    searchOff,
    close,
    plus,
    edit,
    refresh,
    sync,
    signOut,
    register,
    cancel,
    chart,
    scan,
    qrCode,
    offline,
    warning,
    error,
    check,
    hourglass,
    empty,
    theme,
    sun,
    moon,
    phone,
    eye,
    eyeSlash,
    email,
    lock,
    user,
  ];
}

/// THE icon widget: size and colour from the surrounding [IconTheme] (so it
/// works inside IconButton, ListTile, NavigationBar...), "fill" style for
/// active states, optional pink-to-purple gradient, accessibility label.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.filled = false,
    this.gradient = false,
    this.semanticLabel,
  });

  final AppIconData icon;
  final double? size;
  final Color? color;

  /// Phosphor "fill" style (active tab, highlighted info).
  final bool filled;

  /// Paints the icon with the brand gradient instead of [color].
  final bool gradient;

  /// Read by screen readers; `null` = decorative (a tooltip or a text says
  /// the same thing next to it).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final side = size ?? iconTheme.size ?? 24;
    final tint =
        color ?? iconTheme.color ?? Theme.of(context).colorScheme.onSurface;
    final picture = SvgPicture.asset(
      filled ? icon.fillAsset : icon.regularAsset,
      width: side,
      height: side,
      colorFilter: ColorFilter.mode(
        gradient ? AppColors.onGradient : tint,
        BlendMode.srcIn,
      ),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
    if (!gradient) return picture;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: AppColors.brandGradient.createShader,
      child: picture,
    );
  }
}

/// An icon in a round gradient bubble (event details, info rows).
class IconBubble extends StatelessWidget {
  const IconBubble(this.icon, {super.key, this.size = 44});

  final AppIconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.brandGradient,
      ),
      alignment: Alignment.center,
      child: AppIcon(
        icon,
        filled: true,
        size: size * 0.5,
        color: AppColors.onGradient,
      ),
    );
  }
}
