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

  // ── Settings ──────────────────────────────────────────────
  // Figma "Settings screen mock", design px at its 369-wide frame. The screen
  // scales them by its width (see `SettingsScreen`).
  /// Width of the mock's frame, which the Settings screen scales by.
  static const double settingsDesignWidth = 369.0;

  /// A card's height, the box holding its icon, and the card's corner radius
  /// (the box has the same one).
  static const double settingRowHeight = 64.0;
  static const double settingIconBoxWidth = 51.0;
  static const double settingIconBoxHeight = 45.0;
  static const double settingCardRadius = 10.0;

  /// Left edge of the cards and their width; the section headings start further
  /// left but end at the same right edge.
  static const double settingCardLeft = 35.0;
  static const double settingCardWidth = 300.0;
  static const double settingSectionLeft = 16.0;

  /// Space between two cards, between a heading's line and its first card, and
  /// between the last card of a section and the next heading.
  static const double settingCardGap = 11.0;
  static const double settingSectionGap = 18.0;

  /// A section heading's box: its text and the line under it.
  static const double settingSectionHeight = 32.0;

  /// Height of a button in a Settings dialog (Cancel / Save / Delete).
  static const double dialogButtonHeight = 44.0;

  // ── Misc spacing ──────────────────────────────────────────
  static const double spaceXs = 6.0;
  static const double spaceSm = 12.0;
  static const double spaceMd = 24.0;
  static const double spaceLg = 36.0;
  static const double spaceXl = 48.0;
}
