import 'dart:async';
import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';

abstract class AlarmService {
  /// Fires when an alarm starts ringing (sound or vibration-only).
  Stream<AlarmSettings> get ringStream;

  /// With sound off, plays a silent asset: the device still vibrates and wakes
  /// the screen.
  Future<void> setAlarm({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
    required bool soundEnabled,
  });

  Future<bool> stop(int id);
  Future<void> init();

  Future<int?> currentlyRingingId(List<int> ids);
}

class AlarmServiceImpl implements AlarmService {
  @override
  Stream<AlarmSettings> get ringStream {
    AlarmSet? previous;
    // Alarm.ringing replays the current set on every listen; emit only new
    // entries. A cold-start recovery goes through currentlyRingingId().
    return Alarm.ringing.expand((current) {
      final prior = previous;
      previous = current;
      if (prior == null) return const <AlarmSettings>[];
      return current.alarms.where((a) => !prior.containsId(a.id));
    });
  }

  @override
  Future<void> setAlarm({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
    required bool soundEnabled,
  }) async {
    final alarmSettings = AlarmSettings(
      id: id,
      dateTime: dateTime,
      assetAudioPath: soundEnabled ? 'assets/alarm.mp3' : 'assets/silence.wav',
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      // Without it a new alert is dropped while a previous one is still
      // ringing.
      allowAlarmOverlap: true,
      volumeSettings: soundEnabled
          ? VolumeSettings.fade(
              volume: 0.8,
              fadeDuration: const Duration(seconds: 5),
              volumeEnforced: true,
            )
          // Never lower the system alarm stream: if it isn't restored, the
          // user's own alarm clock stays muted.
          : const VolumeSettings.fixed(),
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: 'Dismiss',
        icon: 'notification_icon',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  @override
  Future<bool> stop(int id) => Alarm.stop(id);

  @override
  Future<void> init() => Alarm.init();

  @override
  Future<int?> currentlyRingingId(List<int> ids) async {
    for (final id in ids) {
      if (await Alarm.isRinging(id)) return id;
    }
    return null;
  }
}
