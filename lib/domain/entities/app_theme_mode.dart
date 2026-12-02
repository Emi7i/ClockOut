enum AppThemeMode {
  dark,
  light;

  /// Anything unknown reads as dark.
  static AppThemeMode fromName(String? name) =>
      values.asNameMap()[name] ?? AppThemeMode.dark;
}
