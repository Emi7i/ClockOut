import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:clock_app/domain/entities/active_session.dart';
import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/active_session_repository.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/domain/use_cases/clock_in_use_case.dart';
import 'package:clock_app/domain/use_cases/clock_out_use_case.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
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
  });

  group('ClockBloc', () {
    final tActiveSession = ActiveSession(
      clockedInAt: DateTime.now().subtract(const Duration(hours: 1)),
    );

    blocTest<ClockBloc, ClockState>(
      'emits [ClockIdle] when ClockStarted finds no active session',
      build: () {
        when(() => mockRepository.getActiveSession()).thenAnswer((_) async => null);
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
        isA<ClockIdle>(),
      ],
    );

    group('the saved alarm sound', () {
      ClockBloc build() => ClockBloc(
            clockIn: mockClockIn,
            clockOut: mockClockOut,
            repository: mockRepository,
            settingsRepository: mockSettingsRepository,
            notificationService: mockNotificationService,
          );

      blocTest<ClockBloc, ClockState>(
        'is what the app opens on when no shift runs',
        build: () {
          when(() => mockRepository.getActiveSession())
              .thenAnswer((_) async => null);
          when(() => mockSettingsRepository.getAlarmSoundEnabled())
              .thenAnswer((_) async => true);
          return build();
        },
        act: (bloc) => bloc.add(const ClockStarted()),
        expect: () => [
          isA<ClockIdle>().having((s) => s.alarmEnabled, 'alarmEnabled', true),
        ],
      );

      blocTest<ClockBloc, ClockState>(
        'that cannot be read is off, not an error',
        build: () {
          when(() => mockRepository.getActiveSession())
              .thenAnswer((_) async => null);
          when(() => mockSettingsRepository.getAlarmSoundEnabled())
              .thenThrow(Exception('no such column'));
          return build();
        },
        act: (bloc) => bloc.add(const ClockStarted()),
        expect: () => [
          isA<ClockIdle>().having((s) => s.alarmEnabled, 'alarmEnabled', false),
        ],
      );

      blocTest<ClockBloc, ClockState>(
        'is written when the alarm is switched with no shift running',
        build: () {
          when(() => mockRepository.setAlarmSound(
              enabled: any(named: 'enabled'))).thenAnswer((_) async {});
          return build();
        },
        seed: () => ClockIdle(currentTime: DateTime.now()),
        act: (bloc) => bloc.add(const AlarmToggled(enabled: true)),
        verify: (_) => verify(
                () => mockSettingsRepository.setAlarmSoundEnabled(true))
            .called(1),
      );

      blocTest<ClockBloc, ClockState>(
        'is written when the alarm is switched during a shift too',
        build: () {
          when(() => mockRepository.setAlarmSound(
              enabled: any(named: 'enabled'))).thenAnswer((_) async {});
          when(() => mockRepository.getActiveSession())
              .thenAnswer((_) async => tActiveSession);
          return build();
        },
        seed: () => ClockActive(
          currentTime: DateTime.now(),
          clockedInAt: tActiveSession.clockedInAt,
          remaining: const Duration(hours: 7),
          alarmEnabled: true,
        ),
        act: (bloc) => bloc.add(const AlarmToggled(enabled: false)),
        verify: (_) {
          verify(() => mockSettingsRepository.setAlarmSoundEnabled(false))
              .called(1);
          verify(() => mockRepository.setAlarmSound(enabled: false)).called(1);
        },
      );
    });

    blocTest<ClockBloc, ClockState>(
      'emits [ClockActive] when ClockStarted finds active session',
      build: () {
        when(() => mockRepository.getActiveSession()).thenAnswer((_) async => tActiveSession);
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
        isA<ClockActive>(),
      ],
    );

    group('editing the start time', () {
      late StreamController<int> alertFired;

      ClockBloc build() => ClockBloc(
            clockIn: mockClockIn,
            clockOut: mockClockOut,
            repository: mockRepository,
            settingsRepository: mockSettingsRepository,
            notificationService: mockNotificationService,
          );

      void shiftAlreadyOver({required bool ringing}) {
        // 9 h in: the shift ended an hour ago.
        final session = ActiveSession(
          clockedInAt: DateTime.now().subtract(const Duration(hours: 9)),
        );
        when(() => mockRepository.getActiveSession())
            .thenAnswer((_) async => session);
        when(() => mockRepository.updateActiveClockInTime(any()))
            .thenAnswer((_) async {});
        when(() => mockNotificationService.currentlyRingingId())
            .thenAnswer((_) async => ringing ? 3 : null);
      }

      blocTest<ClockBloc, ClockState>(
        'stops a ringing alarm: the screen no longer says "Stop alarm"',
        build: () {
          shiftAlreadyOver(ringing: true);
          return build();
        },
        act: (bloc) async {
          bloc.add(const ClockStarted());
          await Future<void>.delayed(const Duration(milliseconds: 50));
          // Moved back to 2 h ago: 6 h of the shift are left.
          bloc.add(ClockInTimeEdited(
              DateTime.now().subtract(const Duration(hours: 2))));
        },
        expect: () => [
          isA<ClockActive>().having((s) => s.isRinging, 'isRinging', true),
          isA<ClockActive>()
              .having((s) => s.isRinging, 'isRinging', false)
              .having((s) => s.remaining > Duration.zero, 'time left', true),
        ],
        verify: (_) {
          verify(() => mockNotificationService.cancelAllShiftNotifications())
              .called(1);
        },
      );

      blocTest<ClockBloc, ClockState>(
        'forgets the old "next alarm" (the screen works it out again)',
        build: () {
          shiftAlreadyOver(ringing: false);
          // An alarm rings, which makes the bloc work out its next repeat.
          final fired = StreamController<int>();
          addTearDown(fired.close);
          when(() => mockNotificationService.alertFiredStream)
              .thenAnswer((_) => fired.stream);
          alertFired = fired;
          return build();
        },
        act: (bloc) async {
          bloc.add(const ClockStarted());
          await Future<void>.delayed(const Duration(milliseconds: 50));
          alertFired.add(NotificationService.shiftAlarmId);
          await Future<void>.delayed(const Duration(milliseconds: 50));
          // The bloc now knows when the next alarm is: a repeat after the
          // shift's end. Editing the start moves that end.
          bloc.add(ClockInTimeEdited(
              DateTime.now().subtract(const Duration(hours: 10))));
        },
        // [started, alarm fired, edited]: only the last matters here.
        skip: 2,
        expect: () => [
          isA<ClockActive>()
              .having((s) => s.nextAlarmIn, 'nextAlarmIn', isNull)
              .having((s) => s.isRinging, 'isRinging', false),
        ],
      );
    });

    blocTest<ClockBloc, ClockState>(
      'emits [ClockActive] with alarmEnabled=true when ClockInRequested succeeds and alarm is enabled',
      build: () {
        final session = ActiveSession(
          clockedInAt: DateTime.now(),
          alarmEnabled: true,
        );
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
      expect: () => [
        isA<ClockActive>()
            .having((s) => s.alarmEnabled, 'alarmEnabled', true)
            .having((s) => s.nextAlarmIn, 'nextAlarmIn', isNull),
      ],
    );
  });
}
