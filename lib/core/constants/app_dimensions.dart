/// ─────────────────────────────────────────────────────────────
///  APP DIMENSIONS
///  Layout constants. Edit here to adjust spacing globally.
/// ─────────────────────────────────────────────────────────────
abstract final class AppDimensions {
  // ── Screen padding ────────────────────────────────────────
  static const double screenPaddingH = 20.0;
  static const double screenPaddingV = 18.0;

  /// Height of the home scene's top bar (`GlassTopBar`) below the status bar,
  /// in Figma px at the 388-wide frame (the bar scales it with the screen's
  /// width): the 14 px above the glass buttons, their 54 px and a gap below.
  /// Things that must stay clear of the top bar use it; a test keeps it honest.
  static const double topBarHeight = 76.0;

  // ── Border radius ─────────────────────────────────────────
  static const double radiusSm = 8.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;

  // ── Oval action button ────────────────────────────────────
  static const double ovalWidth = 240.0;
  static const double ovalHeight = 144.0;

  // ── Bottom nav ────────────────────────────────────────────
  static const double navHeight = 84.0;
  static const double waveHeight = 28.0; // height of the wave crest area

  // ── Donut chart ───────────────────────────────────────────
  static const double donutSize = 160.0;
  static const double donutStrokeWidth = 14.0;

  // ── Settings icon box ─────────────────────────────────────
  static const double settingIconBoxSize = 48.0;

  // ── Misc spacing ──────────────────────────────────────────
  static const double spaceXs = 6.0;
  static const double spaceSm = 12.0;
  static const double spaceMd = 24.0;
  static const double spaceLg = 36.0;
  static const double spaceXl = 48.0;
}
