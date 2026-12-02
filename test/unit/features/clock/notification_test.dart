import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:clock_app/domain/entities/active_session.dart';
import 'package:clock_app/domain/entities/clock_out_result.dart';
import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/active_session_repository.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/domain/use_cases/clock_in_use_case.dart';
import 'package:clock_app/domain/use_cases/clock_out_use_case.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/core/services/notification_service.dart';

class MockActiveSessionRepository extends Mock implements ActiveSessionRepository {}
class MockUserSettingsRepository extends Mock implements UserSettingsRepository {}
class MockClockInUseCase extends Mock implements ClockInUseCase {}
class MockClockOutUseCase extends Mock implements ClockOutUseCase {}
class MockNotificationService extends Mock implements NotificationService {}

void main() {
  late MockActiveSessionRepository mockRepository;
  late MockUserSettingsRepository mockSettingsRepository;
  late MockClockInUseCase mockClockIn;
  late MockClockOutUseCase mockClockOut;
  late MockNotificationService mockNotificationService;

  setUpAll(() {
    registerFallbackValue(DateTime.now());
  });

  setUp(() {
    mockRepository = MockActiveSessionRepository();
    mockSettingsRepository = MockUserSettingsRepository();
    mockClockIn = MockClockInUseCase();
    mockClockOut = MockClockOutUseCase();
    mockNotificationService = MockNotificationService();

    // No log yet today, so Start Shift goes straight through.
    when(() => mockRepository.logOnDay(any())).thenAnswer((_) async => null);

    // Default mock behaviors
    when(() => mockNotificationService.scheduleShiftEndNotification(
          scheduledDate: any(named: 'scheduledDate'),
          delayMinutes:  any(named: 'delayMinutes'),
          alarmEnabled:  any(named: 'alarmEnabled'),
        )).thenAnswer((_) async => {});
    when(() => mockNotificationService.scheduleRepeatNotification(
          scheduledDate:  any(named: 'scheduledDate'),
          delayMinutes:   any(named: 'delayMinutes'),
          alarmEnabled:   any(named: 'alarmEnabled'),
          notificationId: any(named: 'notificationId'),
        )).thenAnswer((_) async => {});
    when(() => mockNotificationService.cancelAllShiftNotifications())
        .thenAnswer((_) async => {});
    when(() => mockNotificationService.cancelNotification(any()))
        .thenAnswer((_) async => {});
    when(() => mockNotificationService.alertFiredStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockNotificationService.currentlyRingingId())
        .thenAnswer((_) async => null);
    when(() => mockNotificationService.showAlertFiredNotification(any()))
        .thenAnswer((_) async => {});

    when(() => mockSettingsRepository.getSettings()).thenAnswer((_) async => const UserSettings(
          accentColorHex: 0xFF4CAF50,
          is12HourFormat: false,
          alarmDelayMinutes: 30,
        ));

    // The saved alarm sound (off until the user turns it on).
    when(() => mockSettingsRepository.getAlarmSoundEnabled())
        .thenAnswer((_) async => false);
    when(() => mockSettingsRepository.setAlarmSoundEnabled(any()))
        .thenAnswer((_) async {});

    when(() => mockRepository.getActiveSession()).thenAnswer((_) async => ActiveSession(
          clockedInAt: DateTime.now(),
          alarmEnabled: false,
        ));
  });

  group('ClockBloc Notifications', () {
    final tActiveSession = ActiveSession(
      clockedInAt: DateTime.now(),
      alarmEnabled: false,
    );

    blocTest<ClockBloc, ClockState>(
      'schedules notification when ClockInRequested succeeds',
      build: () {
        when(() => mockClockIn(alarmEnabled: any(named: 'alarmEnabled')))
            .thenAnswer((_) async => tActiveSession);
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      act: (bloc) => bloc.add(const ClockInRequested()),
      verify: (_) {
        verify(() => mockNotificationService.scheduleShiftEndNotification(
              scheduledDate: any(named: 'scheduledDate'),
              delayMinutes:  any(named: 'delayMinutes'),
              alarmEnabled:  any(named: 'alarmEnabled'),
            )).called(1);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'persists the alarm toggle into the session when clocking in with it already on',
      build: () {
        final session = ActiveSession(clockedInAt: DateTime.now(), alarmEnabled: true);
        when(() => mockClockIn(alarmEnabled: any(named: 'alarmEnabled')))
            .thenAnswer((_) async => session);
        when(() => mockRepository.getActiveSession()).thenAnswer((_) async => session);
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockIdle(currentTime: DateTime.now(), alarmEnabled: true),
      act: (bloc) => bloc.add(const ClockInRequested()),
      verify: (_) {
        // Regression guard: toggling the alarm on while idle must carry
        // through to the persisted session, not just the emitted UI state.
        verify(() => mockClockIn(alarmEnabled: true)).called(1);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'cancels notification when ClockOutRequested succeeds',
      build: () {
        when(() => mockClockOut()).thenAnswer((_) async =>
            ClockOutResult(session: tActiveSession, saved: true));
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      act: (bloc) => bloc.add(const ClockOutRequested()),
      verify: (_) {
        verify(() => mockNotificationService.cancelAllShiftNotifications()).called(1);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'the alarm setting is still there after the shift ends (the Alarm '
      'button does not switch itself off)',
      build: () {
        when(() => mockClockOut()).thenAnswer((_) async =>
            ClockOutResult(session: tActiveSession, saved: true));
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: tActiveSession.clockedInAt,
        remaining: const Duration(hours: 1),
        alarmEnabled: true,
      ),
      act: (bloc) => bloc.add(const ClockOutRequested()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.alarmEnabled, 'alarmEnabled', true),
      ],
    );

    blocTest<ClockBloc, ClockState>(
      'coming back to the app with no shift keeps the Alarm button as it was '
      '(ClockStarted runs on every resume)',
      build: () {
        when(() => mockRepository.getActiveSession())
            .thenAnswer((_) async => null);
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockIdle(currentTime: DateTime.now(), alarmEnabled: true),
      act: (bloc) => bloc.add(const ClockStarted()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.alarmEnabled, 'alarmEnabled', true),
      ],
    );

    blocTest<ClockBloc, ClockState>(
      'switching the alarm while one rings silences it: the sign no longer '
      'says "Stop alarm"',
      build: () {
        when(() => mockRepository.setAlarmSound(enabled: any(named: 'enabled')))
            .thenAnswer((_) async => {});
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(const Duration(hours: 9)),
        remaining: Duration.zero,
        alarmEnabled: true,
      ),
      act: (bloc) async {
        bloc.add(const AlertFired(2));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        bloc.add(const AlarmToggled(enabled: false));
      },
      expect: () => [
        isA<ClockActive>().having((s) => s.isRinging, 'ringing', true),
        isA<ClockActive>()
            .having((s) => s.isRinging, 'ringing', false)
            .having((s) => s.alarmEnabled, 'alarmEnabled', false),
      ],
    );

    blocTest<ClockBloc, ClockState>(
      'AlarmToggled with no shift running flips the setting (it is used by the '
      'next Start Shift)',
      build: () {
        when(() => mockRepository.setAlarmSound(enabled: any(named: 'enabled')))
            .thenAnswer((_) async => {});
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockIdle(currentTime: DateTime.now()),
      act: (bloc) => bloc.add(const AlarmToggled(enabled: true)),
      expect: () => [
        isA<ClockIdle>().having((s) => s.alarmEnabled, 'alarmEnabled', true),
      ],
    );

    blocTest<ClockBloc, ClockState>(
      'updates notification when AlarmToggled while clocked in',
      build: () {
        when(() => mockRepository.setAlarmSound(enabled: any(named: 'enabled')))
            .thenAnswer((_) async => {});
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: tActiveSession.clockedInAt,
        remaining: const Duration(minutes: 3),
        alarmEnabled: false,
      ),
      act: (bloc) => bloc.add(const AlarmToggled(enabled: true)),
      verify: (_) {
        verify(() => mockNotificationService.scheduleShiftEndNotification(
              scheduledDate: any(named: 'scheduledDate'),
              delayMinutes:  any(named: 'delayMinutes'),
              alarmEnabled:  any(named: 'alarmEnabled'),
            )).called(1);
      },
    );
  });

  group('ClockBloc Alert Firing', () {
    // Past shift end, so scheduleNextAlarm() lands in the repeat branch.
    final tPastSession = ActiveSession(
      clockedInAt: DateTime.now().subtract(AppConstants.shiftDuration + const Duration(minutes: 5)),
      alarmEnabled: true,
    );

    blocTest<ClockBloc, ClockState>(
      'does not cancel other alerts when one fires',
      build: () {
        when(() => mockRepository.getActiveSession()).thenAnswer((_) async => tPastSession);
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: tPastSession.clockedInAt,
        remaining: Duration.zero,
        alarmEnabled: true,
      ),
      act: (bloc) => bloc.add(const AlertFired(2)),
      verify: (_) {
        // Regression guard: cancelling an unrelated id here can tear down
        // the native alarm service that's actively ringing the real alert.
        verifyNever(() => mockNotificationService.cancelNotification(any()));
      },
    );

    // A verify only counts once, so both arguments are captured together and
    // told apart by type.
    ({List<DateTime> dates, List<int> ids}) scheduledRepeats() {
      final captured = verify(() => mockNotificationService.scheduleRepeatNotification(
            scheduledDate:  captureAny(named: 'scheduledDate'),
            delayMinutes:   any(named: 'delayMinutes'),
            alarmEnabled:   any(named: 'alarmEnabled'),
            notificationId: captureAny(named: 'notificationId'),
          )).captured;
      return (
        dates: captured.whereType<DateTime>().toList(),
        ids: captured.whereType<int>().toList(),
      );
    }

    ClockBloc buildBloc(ActiveSession session) {
      when(() => mockRepository.getActiveSession()).thenAnswer((_) async => session);
      return ClockBloc(
        clockIn: mockClockIn,
        clockOut: mockClockOut,
        repository: mockRepository,
        settingsRepository: mockSettingsRepository,
        notificationService: mockNotificationService,
      );
    }

    blocTest<ClockBloc, ClockState>(
      'a fired alert schedules the next repeats ahead, in different slots than the shift-end alert',
      build: () => buildBloc(tPastSession),
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: tPastSession.clockedInAt,
        remaining: Duration.zero,
        alarmEnabled: true,
      ),
      act: (bloc) => bloc.add(const AlertFired(NotificationService.shiftAlarmId)),
      verify: (_) {
        final ids = scheduledRepeats().ids;
        expect(ids, hasLength(greaterThan(1)));
        expect(ids.toSet(), hasLength(ids.length));
        expect(ids, everyElement(isIn(NotificationService.repeatPoolId)));
      },
    );

    blocTest<ClockBloc, ClockState>(
      'each repeat keeps its own time and slot, whenever it is scheduled',
      build: () => buildBloc(ActiveSession(
        // 95 minutes into the overtime with a 30 minute delay: the next
        // repeat is the 4th, at 120 minutes.
        clockedInAt: DateTime.now()
            .subtract(AppConstants.shiftDuration + const Duration(minutes: 95)),
        alarmEnabled: true,
      )),
      act: (bloc) => bloc.add(const ClockStarted()),
      verify: (_) {
        final (:ids, :dates) = scheduledRepeats();
        expect(ids.first, NotificationService.repeatPoolId[3]);
        for (var i = 1; i < dates.length; i++) {
          expect(dates[i].difference(dates[i - 1]), const Duration(minutes: 30));
        }
        expect(dates.first.isAfter(DateTime.now()), isTrue);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'opening the app after an alert rang and was dismissed while it was closed schedules the next repeats',
      build: () => buildBloc(tPastSession),
      act: (bloc) => bloc.add(const ClockStarted()),
      expect: () => [
        isA<ClockActive>()
            .having((s) => s.isRinging, 'isRinging', false)
            .having((s) => s.nextAlarmIn, 'nextAlarmIn', isNotNull),
      ],
      verify: (_) {
        expect(scheduledRepeats().ids, isNotEmpty);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'opening the app twice schedules the same slots, not new ones',
      build: () => buildBloc(tPastSession),
      act: (bloc) async {
        bloc.add(const ClockStarted());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        bloc.add(const ClockStarted());
      },
      wait: const Duration(milliseconds: 100),
      verify: (_) {
        final ids = scheduledRepeats().ids;
        final half = ids.length ~/ 2;
        expect(ids.sublist(0, half), ids.sublist(half));
      },
    );

    blocTest<ClockBloc, ClockState>(
      'stopping the alarm cancels it and clears the ringing state',
      build: () => ClockBloc(
        clockIn: mockClockIn,
        clockOut: mockClockOut,
        repository: mockRepository,
        settingsRepository: mockSettingsRepository,
        notificationService: mockNotificationService,
      ),
      seed: () => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: tPastSession.clockedInAt,
        remaining: Duration.zero,
        alarmEnabled: true,
        isRinging: true,
      ),
      act: (bloc) => bloc.add(const AlarmStopRequested()),
      expect: () => [
        isA<ClockActive>().having((s) => s.isRinging, 'isRinging', false),
      ],
      verify: (_) {
        verify(() => mockNotificationService.cancelNotification(any())).called(1);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'recovers the ringing state on cold start if an alert is already ringing',
      build: () {
        when(() => mockRepository.getActiveSession()).thenAnswer((_) async => tPastSession);
        when(() => mockNotificationService.currentlyRingingId())
            .thenAnswer((_) async => 3);
        return ClockBloc(
          clockIn: mockClockIn,
          clockOut: mockClockOut,
          repository: mockRepository,
          settingsRepository: mockSettingsRepository,
          notificationService: mockNotificationService,
        );
      },
      act: (bloc) => bloc.add(const ClockStarted()),
      expect: () => [
        isA<ClockActive>().having((s) => s.isRinging, 'isRinging', true),
      ],
    );
  });
}
