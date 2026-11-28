/// The name and words of the app, in ONE place. The Dart package keeps its
/// technical name (`eventpass`); only what people see is "YorPass".
abstract final class AppBrand {
  static const name = 'YorPass';

  /// PROVISIONAL: to confirm with Christelle.
  static const tagline = 'Your campus, your nights.';

  /// Full logo on its pink square: readable in BOTH themes (used in the app).
  static const logoAsset = 'assets/brand/logo_rose.png';

  /// White Y and yellow dots on a transparent background: for dark
  /// backgrounds only (splash, Android adaptive icon foreground).
  static const logoOnDarkAsset = 'assets/brand/logo.png';
}
