import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/core/services/notification_service.dart';
import 'package:clock_app/domain/entities/active_session.dart';
import 'package:clock_app/domain/entities/clock_out_result.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/active_session_repository.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/domain/use_cases/clock_in_use_case.dart';
import 'package:clock_app/domain/use_cases/clock_out_use_case.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements ActiveSessionRepository {}

class _MockSettings extends Mock implements UserSettingsRepository {}

class _MockClockIn extends Mock implements ClockInUseCase {}

class _MockClockOut extends Mock implements ClockOutUseCase {}

class _MockNotifications extends Mock implements NotificationService {}

/// One entry per day: Start Shift asks before replacing today's entry, and a
/// shift inside the grace period reports that it was not saved.
void main() {
  late _MockRepository repository;
  late _MockSettings settings;
  late _MockClockIn clockIn;
  late _MockClockOut clockOut;
  late _MockNotifications notifications;

  final today = DateTime(2026, 11, 24, 9);
  final existing = LogEntry(
    id: 7,
    date: today,
    bonusTime: Duration.zero,
    userEdited: true,
    onlineWork: true,
  );

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repository = _MockRepository();
    settings = _MockSettings();
    clockIn = _MockClockIn();
    clockOut = _MockClockOut();
    notifications = _MockNotifications();

    when(() => settings.getSettings()).thenAnswer((_) async =>
        const UserSettings(
          accentColorHex: 0xFF4CAF50,
          is12HourFormat: false,
          alarmDelayMinutes: 30,
        ));
    when(() => notifications.scheduleShiftEndNotification(
          scheduledDate: any(named: 'scheduledDate'),
          delayMinutes: any(named: 'delayMinutes'),
          alarmEnabled: any(named: 'alarmEnabled'),
        )).thenAnswer((_) async {});
    when(() => notifications.cancelAllShiftNotifications())
        .thenAnswer((_) async {});
    when(() => notifications.alertFiredStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => notifications.currentlyRingingId()).thenAnswer((_) async => null);
    when(() => clockIn(alarmEnabled: any(named: 'alarmEnabled')))
        .thenAnswer((_) async => ActiveSession(clockedInAt: DateTime.now()));
  });

  ClockBloc build() => ClockBloc(
        clockIn: clockIn,
        clockOut: clockOut,
        repository: repository,
        settingsRepository: settings,
        notificationService: notifications,
      );

  ClockIdle idle() => ClockIdle(currentTime: today);

  group('Start Shift when the day already has an entry', () {
    blocTest<ClockBloc, ClockState>(
      'does not start the shift: it goes back to idle with the entry to ask about',
      build: () {
        when(() => repository.logOnDay(any())).thenAnswer((_) async => existing);
        return build();
      },
      seed: idle,
      act: (bloc) => bloc.add(const ClockInRequested()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.conflictingLog, 'conflictingLog', existing),
      ],
      verify: (_) {
        verifyNever(() => clockIn(alarmEnabled: any(named: 'alarmEnabled')));
      },
    );

    blocTest<ClockBloc, ClockState>(
      'starts the shift once the user has agreed to replace the entry',
      build: () {
        when(() => repository.logOnDay(any())).thenAnswer((_) async => existing);
        return build();
      },
      seed: idle,
      act: (bloc) => bloc.add(const ClockInRequested(confirmedReplace: true)),
      expect: () => [isA<ClockActive>()],
      verify: (_) {
        verify(() => clockIn(alarmEnabled: any(named: 'alarmEnabled')))
            .called(1);
      },
    );

    blocTest<ClockBloc, ClockState>(
      'saying no clears the question and starts nothing',
      build: build,
      seed: () => ClockIdle(currentTime: today, conflictingLog: existing),
      act: (bloc) => bloc.add(const ClockInConflictDismissed()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.conflictingLog, 'conflictingLog', isNull),
      ],
      verify: (_) {
        verifyNever(() => clockIn(alarmEnabled: any(named: 'alarmEnabled')));
      },
    );
  });

  group('Start Shift on a day without an entry', () {
    blocTest<ClockBloc, ClockState>(
      'starts straight away, without asking',
      build: () {
        when(() => repository.logOnDay(any())).thenAnswer((_) async => null);
        return build();
      },
      seed: idle,
      act: (bloc) => bloc.add(const ClockInRequested()),
      expect: () => [isA<ClockActive>()],
    );

    blocTest<ClockBloc, ClockState>(
      'is ignored while a shift is already running',
      build: () {
        when(() => repository.logOnDay(any())).thenAnswer((_) async => null);
        return build();
      },
      seed: () => ClockActive(
        currentTime: today,
        clockedInAt: today,
        remaining: const Duration(hours: 8),
      ),
      act: (bloc) => bloc.add(const ClockInRequested()),
      expect: () => <Matcher>[],
      verify: (_) {
        verifyNever(() => clockIn(alarmEnabled: any(named: 'alarmEnabled')));
      },
    );
  });

  group('Clock out and the grace period', () {
    ClockActive active() => ClockActive(
          currentTime: today,
          clockedInAt: today,
          remaining: const Duration(hours: 8),
        );

    blocTest<ClockBloc, ClockState>(
      'a saved shift leaves no "too short" flag',
      build: () {
        when(() => clockOut()).thenAnswer((_) async => ClockOutResult(
            session: ActiveSession(clockedInAt: today), saved: true));
        return build();
      },
      seed: active,
      act: (bloc) => bloc.add(const ClockOutRequested()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.sessionTooShort, 'sessionTooShort', false),
      ],
    );

    blocTest<ClockBloc, ClockState>(
      'a shift inside the grace period is reported as too short',
      build: () {
        when(() => clockOut()).thenAnswer((_) async => ClockOutResult(
            session: ActiveSession(clockedInAt: today), saved: false));
        return build();
      },
      seed: active,
      act: (bloc) => bloc.add(const ClockOutRequested()),
      expect: () => [
        isA<ClockIdle>().having((s) => s.sessionTooShort, 'sessionTooShort', true),
      ],
    );
  });
}
