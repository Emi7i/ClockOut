abstract interface class NotificationService {
  static const int shiftAlarmId = 1;
  static const List<int> repeatPoolId = [2, 3, 4, 5, 6, 7, 8, 9];
  static const List<int> allIds = [shiftAlarmId, ...repeatPoolId];

  /// One-time setup of channels and permissions.
  Future<void> initialize();

  /// Emits the id of each alert that starts ringing.
  Stream<int> get alertFiredStream;

  /// Used to recover the ringing state after a cold start or resume.
  Future<int?> currentlyRingingId();

  /// Stays in the shade after the alarm is dismissed; each call replaces the
  /// previous one.
  Future<void> showAlertFiredNotification(DateTime firedAt);

  Future<void> scheduleShiftEndNotification({
    required DateTime scheduledDate,
    required int delayMinutes,
    required bool alarmEnabled,
  });
  Future<void> scheduleRepeatNotification({
    required DateTime scheduledDate,
    required int delayMinutes,
    required bool alarmEnabled,
    required int notificationId,
  });
  Future<void> cancelAllShiftNotifications();
  Future<void> cancelNotification(int id);
}
