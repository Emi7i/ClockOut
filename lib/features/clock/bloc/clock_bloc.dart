import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/log_entry.dart';
import '../../../domain/use_cases/clock_in_use_case.dart';
import '../../../domain/use_cases/clock_out_use_case.dart';
import '../../../domain/repositories/active_session_repository.dart';
import '../../../domain/repositories/user_settings_repository.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/constants/constants.dart';

part 'clock_event.dart';
part 'clock_state.dart';

/// ─────────────────────────────────────────────────────────────
///  CLOCK BLOC
///  Orchestrates Clock In / Clocked In screen logic.
///  Emits a [ClockTicked] every second while clocked in so the
///  countdown and time display stay live.
/// ─────────────────────────────────────────────────────────────
class ClockBloc extends Bloc<ClockEvent, ClockState> {
  final ClockInUseCase _clockIn;
  final ClockOutUseCase _clockOut;
  final ActiveSessionRepository _repository;
  final UserSettingsRepository _settingsRepository;
  final NotificationService _notificationService;

  static const Duration _shiftDuration = AppConstants.shiftDuration;

  Timer? _ticker;
  StreamSubscription? _alertFiredSubscription;
  DateTime? _nextAlarmAt;
  bool _isRinging = false;
  int _currentNotificationId = NotificationService.shiftAlarmId;

  ClockBloc({
    required ClockInUseCase clockIn,
    required ClockOutUseCase clockOut,
    required ActiveSessionRepository repository,
    required UserSettingsRepository settingsRepository,
    required NotificationService notificationService,
  })  : _clockIn = clockIn,
        _clockOut = clockOut,
        _repository = repository,
        _settingsRepository = settingsRepository,
        _notificationService = notificationService,
        super(const ClockLoading()) {
    on<ClockStarted>(_onStarted);
    on<ClockInRequested>(_onClockIn);
    on<ClockInConflictDismissed>(_onClockInConflictDismissed);
    on<ClockInTimeEdited>(_onClockInTimeEdited);
    on<ClockOutRequested>(_onClockOut);
    on<AlarmToggled>(_onAlarmToggled);
    on<AlarmStopRequested>(_onAlarmStop);
    on<AlertFired>(_onAlertFired);
    on<ClockTicked>(_onTicked);

    _listenToAlertFired();
  }

  void _listenToAlertFired() {
    _alertFiredSubscription =
        _notificationService.alertFiredStream.listen((id) {
      if (NotificationService.allIds.contains(id)) {
        add(AlertFired(id));
      }
    });
  }

  // ── Handlers ──────────────────────────────────────────────

  Future<void> _onStarted(
    ClockStarted event,
    Emitter<ClockState> emit,
  ) async {
    try {
      final active = await _repository.getActiveSession();
      if (active == null) {
        // (This also runs whenever the app comes back to the foreground: the
        // Alarm button keeps what it was set to. When the app has just been
        // opened there is nothing to keep, so it is what was saved last time.)
        emit(ClockIdle(
          currentTime: DateTime.now(),
          alarmEnabled: switch (state) {
            ClockIdle(:final alarmEnabled) => alarmEnabled,
            _ => await _savedAlarmSound(),
          },
        ));
      } else {
        _startTicker();

        // Recover ringing state in case the app was killed/backgrounded
        // while an alert was firing.
        final ringingId = await _notificationService.currentlyRingingId();
        if (ringingId != null) {
          _currentNotificationId = ringingId;
          _isRinging = true;
        }

        emit(_buildActiveState(active.clockedInAt, active.alarmEnabled));
      }
    } catch (e) {
      emit(ClockError(e.toString()));
    }
  }

  Future<void> _onClockIn(
    ClockInRequested event,
    Emitter<ClockState> emit,
  ) async {
    try {
      if (state is ClockActive) return; // already running
      final bool initialAlarmEnabled =
          state is ClockIdle ? (state as ClockIdle).alarmEnabled : false;

      // One entry per day: if today already has one, ask before starting.
      if (!event.confirmedReplace) {
        final existing = await _repository.logOnDay(DateTime.now());
        if (existing != null) {
          emit(ClockIdle(
            currentTime: DateTime.now(),
            alarmEnabled: initialAlarmEnabled,
            conflictingLog: existing,
          ));
          return;
        }
      }

      final session = await _clockIn(alarmEnabled: initialAlarmEnabled);
      _startTicker();

      scheduleNextAlarm();

      emit(_buildActiveState(session.clockedInAt, initialAlarmEnabled));
    } catch (e) {
      emit(ClockError(e.toString()));
    }
  }

  void _onClockInConflictDismissed(
    ClockInConflictDismissed event,
    Emitter<ClockState> emit,
  ) {
    if (state case ClockIdle idle) {
      emit(ClockIdle(
        currentTime: idle.currentTime,
        alarmEnabled: idle.alarmEnabled,
      ));
    }
  }

  Future<void> _onClockInTimeEdited(
    ClockInTimeEdited event,
    Emitter<ClockState> emit,
  ) async {
    if (state is! ClockActive) return;
    try {
      final activeState = state as ClockActive;
      await _repository.updateActiveClockInTime(event.newTime);

      // This stops every alarm, one that is ringing included, so the shift is
      // no longer ringing and the old "next alarm" no longer counts. (The
      // shift can be edited from the "End shift" and "Stop alarm" screens.)
      await _notificationService.cancelAllShiftNotifications();
      _isRinging = false;
      _nextAlarmAt = null;
      scheduleNextAlarm();

      emit(_buildActiveState(event.newTime, activeState.alarmEnabled));
    } catch (e) {
      emit(ClockError(e.toString()));
    }
  }

  Future<void> _onClockOut(
    ClockOutRequested event,
    Emitter<ClockState> emit,
  ) async {
    try {
      // The Alarm button is always on screen, so it keeps its setting when the
      // shift ends instead of switching itself off.
      final alarmEnabled = switch (state) {
        ClockActive(:final alarmEnabled) => alarmEnabled,
        _ => false,
      };
      _ticker?.cancel();
      await _notificationService.cancelAllShiftNotifications();

      _nextAlarmAt = null;
      _isRinging = false;
      final result = await _clockOut();

      emit(ClockIdle(
        currentTime: DateTime.now(),
        alarmEnabled: alarmEnabled,
        sessionTooShort: !result.saved,
      ));
    } catch (e) {
      emit(ClockError(e.toString()));
    }
  }

  Future<void> _onAlarmStop(
      AlarmStopRequested event, Emitter<ClockState> emit) async {
    stopActiveAlarm();
    _isRinging = false;
    if (state case ClockActive active) {
      emit(_buildActiveState(active.clockedInAt, active.alarmEnabled));
    }
  }

  Future<void> _onAlarmToggled(
    AlarmToggled event,
    Emitter<ClockState> emit,
  ) async {
    // Remembered for the next shift and the next time the app opens: the Alarm
    // button and the "Alarm sound" switch in Settings are the same setting.
    await _settingsRepository.setAlarmSoundEnabled(event.enabled);
    // ... and for the shift that is running (a no-op when there is none).
    await _repository.setAlarmSound(enabled: event.enabled);
    // cancel the current notif gracefully
    stopActiveAlarm();

    if (state case ClockActive active) {
      // Switching the alarm silences the one that is ringing, so the sign must
      // not keep saying "Stop alarm".
      _isRinging = false;
      scheduleNextAlarm(override: true); // overrides current notif
      emit(_buildActiveState(active.clockedInAt, event.enabled));
    } else if (state case ClockIdle idle) {
      emit(ClockIdle(
        currentTime: idle.currentTime,
        alarmEnabled: event.enabled,
      ));
    }
  }

  Future<void> _onAlertFired(AlertFired event, Emitter<ClockState> emit) async {
    // Sync to the id that actually just rang — don't trust whatever was
    // last set on a manual stop, since the user may have missed dismissing
    // one or more repeats in between.
    //
    // Note: we deliberately don't cancel other pool ids here. Calling
    // Alarm.stop() on an unrelated id reaches into the same native alarm
    // service that's ringing the real alert, and on a cold start (e.g. the
    // screen was locked and the full-screen intent just relaunched the app)
    // that races with the media player spinning up and can tear the whole
    // service down a second in, killing the real alarm's vibration/sound.
    // allowAlarmOverlap on AlarmService already guarantees the newest alert
    // rings regardless of a stale previous one.
    _currentNotificationId = event.id;
    _notificationService.showAlertFiredNotification(DateTime.now());

    // Both the sound and vibration-only variants are real alarms now, so the
    // ringing screen should show either way, not just when sound is on.
    _isRinging = true;

    if (state case ClockActive active) {
      emit(_buildActiveState(active.clockedInAt, active.alarmEnabled));
    }
    scheduleNextAlarm();
  }

  void _onTicked(ClockTicked event, Emitter<ClockState> emit) {
    if (state case ClockActive active) {
      emit(_buildActiveState(active.clockedInAt, active.alarmEnabled));
    }
  }

  // ── Helpers ───────────────────────────────────────────────

  /// The alarm sound the user last chose. A preference that cannot be read is
  /// not worth an error screen: off (a silent notification) is the safe answer.
  Future<bool> _savedAlarmSound() async {
    try {
      return await _settingsRepository.getAlarmSoundEnabled();
    } catch (e) {
      developer.log(e.toString());
      return false;
    }
  }

  /// This function schedules the next alarm automatically
  void scheduleNextAlarm({bool override = false}) async {
    try {
      final active = await _repository.getActiveSession();
      final settings = await _settingsRepository.getSettings();
      final endOfShift = active?.clockedInAt.add(_shiftDuration);

      // If shift hasn't ended yet, schedule a shift end alarm
      // We need a buffer of 2 seconds to avoid race condition
      if (endOfShift!.isAfter(DateTime.now().add(const Duration(seconds: 2)))) {
        await _notificationService.scheduleShiftEndNotification(
          scheduledDate: endOfShift,
          delayMinutes: settings.alarmDelayMinutes,
          alarmEnabled: active!.alarmEnabled,
        );
      } else {
        final delay = Duration(minutes: settings.alarmDelayMinutes);
        DateTime nextRepeat = endOfShift.add(delay);

        while (nextRepeat.isBefore(DateTime.now())) {
          nextRepeat = nextRepeat.add(delay);
        }

        _nextAlarmAt = nextRepeat;
        var notifToSchedule =
            override ? _currentNotificationId : _getNextRepeatId();

        await _notificationService.scheduleRepeatNotification(
          scheduledDate: nextRepeat,
          delayMinutes: settings.alarmDelayMinutes,
          alarmEnabled: active!.alarmEnabled,
          // Alarm toggle needs to override current notif
          notificationId: notifToSchedule,
        );
      }
    } catch (e) {
      developer.log(e.toString());
    }
  }

  void stopActiveAlarm() async {
    await _notificationService.cancelNotification(_currentNotificationId);
  }

  /// This function just returns what should be the next notif id
  /// It doesn't change the _currentNotificationId
  int _getNextRepeatId() {
    // If _currentNotificationId == 4 return 2
    if (_currentNotificationId >= NotificationService.repeatPoolId.last) {
      return NotificationService.repeatPoolId[0];
    } else {
      return _currentNotificationId + 1;
    }
  }

  ClockActive _buildActiveState(DateTime clockedInAt, bool alarmEnabled) {
    final now = DateTime.now();
    final elapsed = now.difference(clockedInAt);
    final remaining = _shiftDuration - elapsed;

    Duration? nextAlarmIn;
    if (_nextAlarmAt != null) {
      nextAlarmIn = _nextAlarmAt!.difference(now);
      if (nextAlarmIn.isNegative) nextAlarmIn = Duration.zero;
    }

    return ClockActive(
      currentTime: now,
      clockedInAt: clockedInAt,
      remaining: remaining.isNegative ? Duration.zero : remaining,
      alarmEnabled: alarmEnabled,
      nextAlarmIn: nextAlarmIn,
      isRinging: _isRinging,
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const ClockTicked()),
    );
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    _alertFiredSubscription?.cancel();
    return super.close();
  }
}
