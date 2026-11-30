class AppConstants {
  static const String dbName = 'clockout_database.db';
  static const int dbVersion = 5;

  /// Standard shift length. Single source of truth for both alarm
  /// scheduling (ClockBloc) and log bonus-time calculation.
  static const Duration shiftDuration = Duration(hours: 8);

  /// Grace period for a clock-out. A shift that ends sooner than this after
  /// clocking in is thrown away instead of being written to the logs, so a
  /// mistaken Start Shift leaves no trace. A shift of exactly this long is kept.
  static const Duration clockOutGracePeriod = Duration(minutes: 10);

  /// Vacation days a year until the user changes it in Settings (the setting
  /// is `UserSettings.annualVacationDays`). The count starts again on
  /// January 1.
  static const int annualVacationDays = 22;

  /// The least and the most days a year the Settings dialog lets the user pick.
  static const int minAnnualVacationDays = 1;
  static const int maxAnnualVacationDays = 60;

  /// Remote days a week (Sunday to Saturday) until the user changes it in
  /// Settings (`UserSettings.remoteDaysPerWeek`).
  static const int remoteDaysPerWeek = 1;

  /// The least and the most remote days a week the Settings dialog offers.
  /// Zero means no remote days.
  static const int minRemoteDaysPerWeek = 0;
  static const int maxRemoteDaysPerWeek = 7;

  /// Bonus hours that pay for one vacation day taken from the bank: the length
  /// of one lap of the Night moon, and what "N days ready" counts in.
  static const Duration bonusPerVacationDay = Duration(hours: 8);

  /// When a remote day starts. A remote day is stored as a regular shift of
  /// exactly [shiftDuration] from this time (bonus 0).
  static const Duration remoteDayStart = Duration(hours: 9);

  /// Length of the Figma Day→Night timeline (1.39559 s). The scene
  /// controller's 0..1 value maps linearly onto it.
  static const Duration sceneDuration = Duration(milliseconds: 1396);

  /// Length of the Figma "Start Shift" UFO timeline (3 s). Played once,
  /// forward, when a shift starts.
  static const Duration shiftIntroDuration = Duration(seconds: 3);

  /// How fast the dashed ring turns, in full turns per second. Decorative
  /// only; it is not tied to the shift timer.
  static const double ringTurnsPerSecond = 0.02;

  /// Clock-out: how long the UFO's lap around the Earth takes when the shift
  /// ran the full 8 h (the UFO starts at the right end). Shorter laps, from
  /// further left, take proportionally less, so the speed stays the same.
  static const Duration clockOutLoopDuration = Duration(milliseconds: 1300);
  /// Debug builds only: fast-forward for the UFO's orbit. 960 makes an 8 h
  /// shift take 30 s. Toggled from the debug strip on the home screen.
  static const double debugTimeScale = 960;

  /// Opacity of the dashed ring once it has faded in: 0 = invisible,
  /// 1 = solid white. Change it here.
  static const double ringOpacity = 0.34;

  /// The caption above the ring ("Feeding cats ..."): one loop of its dots
  /// (none → . → .. → ...), and the cross-fade when the hour's caption changes.
  static const Duration captionDotsLoop = Duration(milliseconds: 1600);
  static const Duration captionChangeFade = Duration(milliseconds: 300);

  /// One loop of the "sliding arrows" (Day "statistics" and Night "shift"): the
  /// bright arrow sliding up and down (Figma: 2 s; Night's Figma loop is 3.5 s
  /// but ends in a rest, which is left out so it loops at once).
  static const Duration slidingArrowsLoop = Duration(milliseconds: 2000);

  /// Vertical swipe distance (px, after the touch slop) that counts as a
  /// deliberate swipe. Only the direction matters, not speed or length.
  static const double sceneSwipeMinDistance = 24;
}
