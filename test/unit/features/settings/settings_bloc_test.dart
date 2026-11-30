import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';

class MockUserSettingsRepository extends Mock implements UserSettingsRepository {}

class UserSettingsFake extends Fake implements UserSettings {}

void main() {
  late MockUserSettingsRepository mockSettingsRepo;

  setUpAll(() {
    registerFallbackValue(UserSettingsFake());
  });

  setUp(() {
    mockSettingsRepo = MockUserSettingsRepository();
  });

  group('SettingsBloc', () {
    const tSettings = UserSettings(
      accentColorHex: 0xFF4CAF50,
      is12HourFormat: false,
      alarmDelayMinutes: 30,
    );

    blocTest<SettingsBloc, SettingsState>(
      'emits [SettingsLoaded] when SettingsStarted succeeds',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async => tSettings);
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
        );
      },
      act: (bloc) => bloc.add(const SettingsStarted()),
      expect: () => [
        isA<SettingsLoaded>(),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'emits updated state and calls repository when ClockFormatToggled',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async => tSettings);
        when(() => mockSettingsRepo.updateSettings(any())).thenAnswer((_) async => {});
        return SettingsBloc(
          settingsRepo: mockSettingsRepo,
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

  group('SettingsBloc: vacation days a year', () {
    const loaded = SettingsLoaded(
      accentColor: Color(0xFFC8F000),
      is12HourFormat: true,
      alarmDelayMinutes: 45,
      recentColors: [Color(0xFF00E5FF)],
      annualVacationDays: 25,
    );

    /// The settings row the bloc wrote last.
    UserSettings written() =>
        verify(() => mockSettingsRepo.updateSettings(captureAny()))
            .captured
            .last as UserSettings;

    blocTest<SettingsBloc, SettingsState>(
      'loads the saved allowance',
      build: () {
        when(() => mockSettingsRepo.getSettings()).thenAnswer((_) async =>
            const UserSettings(
              accentColorHex: 0xFF4CAF50,
              is12HourFormat: false,
              alarmDelayMinutes: 30,
              annualVacationDays: 28,
            ));
        return SettingsBloc(settingsRepo: mockSettingsRepo);
      },
      act: (bloc) => bloc.add(const SettingsStarted()),
      expect: () => [
        isA<SettingsLoaded>()
            .having((s) => s.annualVacationDays, 'annualVacationDays', 28),
      ],
    );

    blocTest<SettingsBloc, SettingsState>(
      'VacationDaysChanged shows the new number and saves the whole row',
      build: () {
        when(() => mockSettingsRepo.updateSettings(any()))
            .thenAnswer((_) async {});
        return SettingsBloc(settingsRepo: mockSettingsRepo);
      },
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
        expect(row.accentColorHex, 0xFFC8F000);
        expect(row.is12HourFormat, true);
        expect(row.alarmDelayMinutes, 45);
        expect(row.recentAccentColors, [0xFF00E5FF]);
      },
    );

    blocTest<SettingsBloc, SettingsState>(
      'the number is kept inside the limits the dialog offers',
      build: () {
        when(() => mockSettingsRepo.updateSettings(any()))
            .thenAnswer((_) async {});
        return SettingsBloc(settingsRepo: mockSettingsRepo);
      },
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

    // The trap: every handler writes the whole row, so one that forgot the new
    // field would quietly put the default back.
    for (final (name, event) in <(String, SettingsEvent)>[
      ('the accent colour', const AccentColorChanged(Color(0xFFFF4081))),
      ('the clock format', const ClockFormatToggled()),
      ('the alarm delay', const TimeDelayChanged(15)),
    ]) {
      blocTest<SettingsBloc, SettingsState>(
        'changing $name keeps the vacation days',
        build: () {
          when(() => mockSettingsRepo.updateSettings(any()))
              .thenAnswer((_) async {});
          return SettingsBloc(settingsRepo: mockSettingsRepo);
        },
        seed: () => loaded,
        act: (bloc) => bloc.add(event),
        verify: (_) => expect(written().annualVacationDays, 25),
      );
    }
  });
}
