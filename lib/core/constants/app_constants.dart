class AppConstants {
  static const String dbName = 'clockout_database.db';
  static const int dbVersion = 5;

  /// Used by both alarm scheduling (ClockBloc) and the bonus-time calculation.
  static const Duration shiftDuration = Duration(hours: 8);

  /// A clock-out sooner than this after clock-in writes no log.
  static const Duration clockOutGracePeriod = Duration(minutes: 10);

  /// Default for `UserSettings.annualVacationDays`.
  static const int annualVacationDays = 22;
  static const int minAnnualVacationDays = 1;
  static const int maxAnnualVacationDays = 60;

  /// Default for `UserSettings.remoteDaysPerWeek`.
  static const int remoteDaysPerWeek = 1;
  static const int minRemoteDaysPerWeek = 0;
  static const int maxRemoteDaysPerWeek = 7;

  /// One lap of the Night moon.
  static const Duration bonusPerVacationDay = Duration(hours: 8);

  /// A remote day is stored as a shift of [shiftDuration] from this time.
  static const Duration remoteDayStart = Duration(hours: 9);

  static const Duration sceneDuration = Duration(milliseconds: 1396);
  static const Duration shiftIntroDuration = Duration(seconds: 3);

  /// Decorative only; not tied to the shift timer.
  static const double ringTurnsPerSecond = 0.02;

  /// Lap for a full 8h shift; shorter shifts scale down so the speed is
  /// constant.
  static const Duration clockOutLoopDuration = Duration(milliseconds: 1300);

  /// Debug builds only. 960 makes an 8h shift take 30 s.
  static const double debugTimeScale = 960;

  static const double ringOpacity = 0.34;

  static const Duration captionDotsLoop = Duration(milliseconds: 1600);
  static const Duration captionChangeFade = Duration(milliseconds: 300);

  static const Duration slidingArrowsLoop = Duration(milliseconds: 2000);

  /// Only the direction of a swipe matters, not its speed or length.
  static const double sceneSwipeMinDistance = 24;
}
