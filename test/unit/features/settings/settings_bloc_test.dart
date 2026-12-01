import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/domain/entities/app_theme_mode.dart';
import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';

class MockUserSettingsRepository extends Mock implements UserSettingsRepository {}

class MockLogRepository extends Mock implements LogRepository {}

class UserSettingsFake extends Fake implements UserSettings {}

void main() {
  late MockUserSettingsRepository mockSettingsRepo;
  late MockLogRepository mockLogRepo;

  setUpAll(() {
    registerFallbackValue(UserSettingsFake());
  });

  setUp(() {
    mockSettingsRepo = MockUserSettingsRepository();
    mockLogRepo = MockLogRepository();
  });

  group('SettingsBloc', () {
    const tSettings = UserSettings(
      accentColorHex: 0xFF4CAF50,
      is12HourFormat: false,
      alarmDelayMinutes: 30,
    );

    blocTest<SettingsBloc, SettingsState>(
      'deleting all logs empties the log store and leaves settings alone',
      build: () {
        when(() => mockLogRepo.deleteAllLogs()).thenAnswer((_) async {});
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        );
      },
      act: (bloc) => bloc.add(const AllLogsDeleteRequested()),
      expect: () => const <SettingsState>[],
      verify: (_) {
        verify(() => mockLogRepo.deleteAllLogs()).called(1);
        verifyNever(() => mockSettingsRepo.updateSettings(any()));
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'emits [SettingsLoaded] when SettingsStarted succeeds',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async => tSettings);
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        );
      },
      act: (bloc) => bloc.add(const SettingsStarted()),
      expect: () => [
        isA<SettingsLoaded>(),
      ],
    );

    test('starts already loaded when given initial settings', () {
      final bloc = SettingsBloc(
        settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        initial: SettingsLoaded.fromSettings(tSettings),
      );
      addTearDown(bloc.close);

      expect(
        bloc.state,
        isA<SettingsLoaded>()
            .having((s) => s.accentColor, 'accentColor', const Color(0xFF4CAF50)),
      );
    });

    blocTest<SettingsBloc, SettingsState>(
      'emits updated state and calls repository when ClockFormatToggled',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async => tSettings);
        when(() => mockSettingsRepo.updateSettings(any())).thenAnswer((_) async => {});
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        );
      },
      seed: () => SettingsLoaded(
        accentColor: Color(tSettings.accentColorHex),
        is12HourFormat: tSettings.is12HourFormat,
        alarmDelayMinutes: tSettings.alarmDelayMinutes,
      ),
      act: (bloc) => bloc.add(const ClockFormatToggled()),
      expect: () => [
        isA<SettingsLoaded>().having((s) => s.is12HourFormat, 'is12HourFormat', true),
      ],
      verify: (_) {
        verify(() => mockSettingsRepo.updateSettings(any())).called(1);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'adds a newly picked accent color to the front of recentColors',
      build: () {
        when(() => mockSettingsRepo.updateSettings(any())).thenAnswer((_) async => {});
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        );
      },
      seed: () => const SettingsLoaded(
        accentColor: Color(0xFFC8F000),
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        recentColors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
      ),
      act: (bloc) => bloc.add(const AccentColorChanged(Color(0xFFFF4081))),
      expect: () => [
        isA<SettingsLoaded>().having(
          (s) => s.recentColors,
          'recentColors',
          const [Color(0xFFFF4081), Color(0xFF00E5FF), Color(0xFF7C4DFF)],
        ),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'does not duplicate a color already in recentColors, and caps at 5',
      build: () {
        when(() => mockSettingsRepo.updateSettings(any())).thenAnswer((_) async => {});
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
          logRepo: mockLogRepo,
        );
      },
      seed: () => const SettingsLoaded(
        accentColor: Color(0xFFC8F000),
        is12HourFormat: false,
        alarmDelayMinutes: 30,
        recentColors: [
          Color(0xFF00E5FF),
          Color(0xFF7C4DFF),
          Color(0xFFFF4081),
          Color(0xFFFFAB40),
          Color(0xFF69F0AE),
        ],
      ),
      act: (bloc) => bloc.add(const AccentColorChanged(Color(0xFF7C4DFF))),
      expect: () => [
        isA<SettingsLoaded>().having(
          (s) => s.recentColors,
          'recentColors',
          const [
            Color(0xFF7C4DFF),
            Color(0xFF00E5FF),
            Color(0xFFFF4081),
            Color(0xFFFFAB40),
            Color(0xFF69F0AE),
          ],
        ),
      ],
    );
  });

  group('SettingsBloc: vacation days a year and remote days a week', () {
    const loaded = SettingsLoaded(
      accentColor: Color(0xFFC8F000),
      is12HourFormat: true,
      alarmDelayMinutes: 45,
      recentColors: [Color(0xFF00E5FF)],
      annualVacationDays: 25,
      remoteDaysPerWeek: 3,
    );

    /// The settings row the bloc wrote last.
    UserSettings written() =>
        verify(() => mockSettingsRepo.updateSettings(captureAny()))
            .captured
            .last as UserSettings;

    SettingsBloc buildSaving() {
      when(() => mockSettingsRepo.updateSettings(any()))
          .thenAnswer((_) async {});
      return SettingsBloc(settingsRepo: mockSettingsRepo, logRepo: mockLogRepo);
    }

    blocTest<SettingsBloc, SettingsState>(
      'loads the saved allowances',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async =>
            const UserSettings(
              accentColorHex: 0xFF4CAF50,
              is12HourFormat: false,
              alarmDelayMinutes: 30,
              annualVacationDays: 28,
              remoteDaysPerWeek: 2,
            ));
        return SettingsBloc(settingsRepo: mockSettingsRepo, logRepo: mockLogRepo);
      },
      act: (bloc) => bloc.add(const SettingsStarted()),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.annualVacationDays, 'annualVacationDays', 28)
            .having((s) => s.remoteDaysPerWeek, 'remoteDaysPerWeek', 2),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'VacationDaysChanged shows the new number and saves the whole row',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc.add(const VacationDaysChanged(30)),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.annualVacationDays, 'annualVacationDays', 30),
      ],
      verify: (_) {
        final row = written();
        expect(row.annualVacationDays, 30);
        // Everything else is written as it was.
        expect(row.remoteDaysPerWeek, 3);
        expect(row.accentColorHex, 0xFFC8F000);
        expect(row.is12HourFormat, true);
        expect(row.alarmDelayMinutes, 45);
        expect(row.recentAccentColors, [0xFF00E5FF]);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'RemoteDaysChanged shows the new number and saves the whole row',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc.add(const RemoteDaysChanged(5)),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.remoteDaysPerWeek, 'remoteDaysPerWeek', 5),
      ],
      verify: (_) {
        final row = written();
        expect(row.remoteDaysPerWeek, 5);
        expect(row.annualVacationDays, 25);
        expect(row.accentColorHex, 0xFFC8F000);
        expect(row.is12HourFormat, true);
        expect(row.alarmDelayMinutes, 45);
        expect(row.recentAccentColors, [0xFF00E5FF]);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'zero remote days is allowed',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc.add(const RemoteDaysChanged(0)),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.remoteDaysPerWeek, 'remoteDaysPerWeek', 0),
      ],
      verify: (_) => expect(written().remoteDaysPerWeek, 0),
    );

    blocTest<SettingsBloc, SettingsState>(
      'the vacation days are kept inside the limits the dialog offers',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc
        ..add(const VacationDaysChanged(500))
        ..add(const VacationDaysChanged(-3)),
      expect: () => [
        isA<SettingsLoaded>().having((s) => s.annualVacationDays,
            'annualVacationDays', AppConstants.maxAnnualVacationDays),
        isA<SettingsLoaded>().having((s) => s.annualVacationDays,
            'annualVacationDays', AppConstants.minAnnualVacationDays),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'the remote days are kept inside the limits the dialog offers',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc
        ..add(const RemoteDaysChanged(99))
        ..add(const RemoteDaysChanged(-3)),
      expect: () => [
        isA<SettingsLoaded>().having((s) => s.remoteDaysPerWeek,
            'remoteDaysPerWeek', AppConstants.maxRemoteDaysPerWeek),
        isA<SettingsLoaded>().having((s) => s.remoteDaysPerWeek,
            'remoteDaysPerWeek', AppConstants.minRemoteDaysPerWeek),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'loads the saved theme',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async =>
            const UserSettings(
              accentColorHex: 0xFF4CAF50,
              is12HourFormat: false,
              alarmDelayMinutes: 30,
              themeMode: AppThemeMode.light,
            ));
        return SettingsBloc(settingsRepo: mockSettingsRepo, logRepo: mockLogRepo);
      },
      act: (bloc) => bloc.add(const SettingsStarted()),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.themeMode, 'themeMode', AppThemeMode.light),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'ThemeModeChanged shows the new theme and saves the whole row',
      build: buildSaving,
      seed: () => loaded,
      act: (bloc) => bloc.add(const ThemeModeChanged(AppThemeMode.light)),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.themeMode, 'themeMode', AppThemeMode.light),
      ],
      verify: (_) {
        final row = written();
        expect(row.themeMode, AppThemeMode.light);
        // Everything else is written as it was.
        expect(row.annualVacationDays, 25);
        expect(row.remoteDaysPerWeek, 3);
        expect(row.accentColorHex, 0xFFC8F000);
        expect(row.is12HourFormat, true);
        expect(row.alarmDelayMinutes, 45);
        expect(row.recentAccentColors, [0xFF00E5FF]);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'ThemeModeChanged does nothing until the settings are loaded',
      build: buildSaving,
      act: (bloc) => bloc.add(const ThemeModeChanged(AppThemeMode.light)),
      expect: () => const <SettingsState>[],
      verify: (_) => verifyNever(() => mockSettingsRepo.updateSettings(any())),
    );

    // The same trap for the theme: changing any other setting must not put it
    // back to dark.
    for (final (name, event) in <(String, SettingsEvent)>[
      ('the accent colour', const AccentColorChanged(Color(0xFFFF4081))),
      ('the clock format', const ClockFormatToggled()),
      ('the alarm delay', const TimeDelayChanged(15)),
      ('the vacation days', const VacationDaysChanged(30)),
      ('the remote days', const RemoteDaysChanged(5)),
    ]) {
      blocTest<SettingsBloc, SettingsState>(
        'changing $name keeps the theme',
        build: buildSaving,
        seed: () => loaded.copyWith(themeMode: AppThemeMode.light),
        act: (bloc) => bloc.add(event),
        verify: (_) => expect(written().themeMode, AppThemeMode.light),
      );
    }

    // The trap: every handler writes the whole row, so one that forgot a field
    // would quietly put its default back.
    for (final (name, event, vacation, remote) in <(String, SettingsEvent, int, int)>[
      ('the accent colour', const AccentColorChanged(Color(0xFFFF4081)), 25, 3),
      ('the clock format', const ClockFormatToggled(), 25, 3),
      ('the alarm delay', const TimeDelayChanged(15), 25, 3),
      ('the vacation days', const VacationDaysChanged(30), 30, 3),
      ('the remote days', const RemoteDaysChanged(5), 25, 5),
    ]) {
      blocTest<SettingsBloc, SettingsState>(
        'changing $name keeps the other allowance',
        build: buildSaving,
        seed: () => loaded,
        act: (bloc) => bloc.add(event),
        verify: (_) {
          final row = written(); // (verify() can be used once per call)
          expect(row.annualVacationDays, vacation);
          expect(row.remoteDaysPerWeek, remote);
        },
      );
    }
  });
}
