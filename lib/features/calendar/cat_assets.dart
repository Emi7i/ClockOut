import '../../domain/entities/log_entry.dart';

abstract final class CatAssets {
  /// The paths are the dark cats; [themed] turns one into its light cat.
  static const String _variant = '_dark';

  static const String _dir = 'assets/cats';
  static const String remoteWork = '$_dir/remote_work_cat$_variant.svg';
  static const String bonusTime = '$_dir/bonus_time_cat$_variant.svg';
  static const String earlyLeave = '$_dir/early_leave_cat$_variant.svg';
  static const String worker = '$_dir/worker_cat$_variant.svg';

  static const String vacation = '$_dir/vacation_cat$_variant.svg';

  static String themed(String asset, {required bool light}) =>
      light ? asset.replaceFirst('$_variant.svg', '.svg') : asset;

  static String forLog(LogEntry log) {
    switch (log.type) {
      case LogType.vacation:
        return vacation;
      case LogType.remote:
        return remoteWork;
      case LogType.normal:
        return switch (log.status) {
          LogStatus.early => bonusTime,
          LogStatus.late => earlyLeave,
          LogStatus.onTime => worker,
        };
    }
  }
}
