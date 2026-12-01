import '../entities/user_settings.dart';

abstract interface class UserSettingsRepository {
  static late UserSettingsRepository Function() build;

  Future<UserSettings> getSettings();

  Future<void> updateSettings(UserSettings settings);

  /// Kept out of [UserSettings] on purpose: SettingsBloc rewrites that whole
  /// row and would put back a stale copy.
  Future<bool> getAlarmSoundEnabled();

  Future<void> setAlarmSoundEnabled(bool enabled);
}
