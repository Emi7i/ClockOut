import '../entities/user_settings.dart';

/// ─────────────────────────────────────────────────────────────
///  USER SETTINGS REPOSITORY  –  Abstract Contract
/// ─────────────────────────────────────────────────────────────
abstract interface class UserSettingsRepository {
  static late UserSettingsRepository Function() build;

  /// Fetches the current user settings.
  Future<UserSettings> getSettings();

  /// Updates the user settings.
  Future<void> updateSettings(UserSettings settings);

  /// Whether the alarm sound is on: the Alarm button of the home scene and the
  /// "Alarm sound" switch in Settings (false until the user turns it on).
  ///
  /// Kept apart from [UserSettings] on purpose: the Settings screen writes the
  /// whole [UserSettings] row from what it loaded, and the Alarm button can
  /// change this meanwhile, so a copy in that row would be put back by the next
  /// unrelated change. This value has its own read and write instead.
  Future<bool> getAlarmSoundEnabled();

  Future<void> setAlarmSoundEnabled(bool enabled);
}
