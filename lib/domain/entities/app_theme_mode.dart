/// ─────────────────────────────────────────────────────────────
///  APP THEME MODE  –  Domain Entity
///  Which look the user picked in Settings ("Theme"). Pure Dart, so it is not
///  Flutter's `ThemeMode`. The name of the value is what is stored.
///
///  Phase 1: the choice is saved and shown, but the app is still drawn dark
///  whatever it is; nothing reads it yet.
/// ─────────────────────────────────────────────────────────────
enum AppThemeMode {
  /// The look the app has always had, and the default.
  dark,
  light;

  /// The value saved by [name], or [dark] for anything else (a missing or
  /// unknown value never breaks the settings).
  static AppThemeMode fromName(String? name) =>
      values.asNameMap()[name] ?? AppThemeMode.dark;
}
