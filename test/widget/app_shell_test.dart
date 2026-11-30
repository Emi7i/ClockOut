import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/app_shell.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/domain/entities/app_theme_mode.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/use_cases/adjust_bank_use_case.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/calendar/screens/calendar_screen.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/screens/home_screen.dart';
import 'package:clock_app/features/logs/bloc/logs_bloc.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:clock_app/features/settings/screens/settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/memory_bank_repository.dart';
import '../helpers/memory_log_repository.dart';

class _MockClockBloc extends MockBloc<ClockEvent, ClockState>
    implements ClockBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockLogsBloc extends MockBloc<LogsEvent, LogsState>
    implements LogsBloc {}

class _MockNightStats extends MockCubit<NightStatsState>
    implements NightStatsCubit {}

class _MockGetLogs extends Mock implements GetLogsUseCase {}

class _MockLogRepository extends Mock implements LogRepository {}

void main() {
  setUpAll(() => registerFallbackValue(const ClockStarted()));

  late _MockClockBloc clockBloc;
  late _MockNightStats nightStats;
  late StreamController<ClockState> states;
  late ClockState current;
  late MemoryBankRepository bank;

  void emit(ClockState s) {
    current = s;
    states.add(s);
  }

  Future<void> pumpShell(
    WidgetTester tester, {
    ClockState? initial,
    Duration bankStart = Duration.zero,
    AppThemeMode themeMode = AppThemeMode.dark,
  }) async {
    await tester.runAsync(() async {
      final dir = Platform.environment['FLUTTER_ROOT'] ?? '';
      final roboto = FontLoader('Roboto');
      for (final f in ['regular', 'medium', 'bold']) {
        final file =
            File('$dir/bin/cache/artifacts/material_fonts/roboto-$f.ttf');
        if (!file.existsSync()) return;
        roboto.addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())));
      }
      await roboto.load();
      final iceland = FontLoader('Iceland')
        ..addFont(Future.value(ByteData.sublistView(
            File('assets/fonts/Iceland-Regular.ttf').readAsBytesSync())));
      await iceland.load();
    });
    tester.view.physicalSize = const Size(388 * 2, 764 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    clockBloc = _MockClockBloc();
    final settingsBloc = _MockSettingsBloc();
    final logsBloc = _MockLogsBloc();
    nightStats = _MockNightStats();
    final getLogs = _MockGetLogs();
    // The bank is real (in memory), so Settings can really change it.
    bank = MemoryBankRepository(bankStart);
    states = StreamController<ClockState>.broadcast();
    addTearDown(states.close);
    current = initial ?? ClockIdle(currentTime: DateTime(2026, 11, 24, 9));
    when(() => clockBloc.state).thenAnswer((_) => current);
    when(() => clockBloc.stream).thenAnswer((_) => states.stream);
    when(() => settingsBloc.state).thenReturn(const SettingsLoaded(
      accentColor: Color(0xFF3685DF),
      is12HourFormat: true,
      alarmDelayMinutes: 15,
    ).copyWith(themeMode: themeMode));
    when(() => logsBloc.state).thenReturn(const LogsLoading());
    when(() => nightStats.state).thenReturn(NightStatsState());
    when(() => nightStats.refresh()).thenAnswer((_) async {});
    when(() => getLogs()).thenAnswer((_) async => []);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        RepositoryProvider<GetLogsUseCase>.value(value: getLogs),
        RepositoryProvider<GetStartingBalanceUseCase>.value(
            value: GetStartingBalanceUseCase(bank)),
        RepositoryProvider<AdjustBankUseCase>.value(
            value: AdjustBankUseCase(MemoryLogRepository(), bank)),
        RepositoryProvider<LogRepository>.value(value: _MockLogRepository()),
        BlocProvider<ClockBloc>.value(value: clockBloc),
        BlocProvider<SettingsBloc>.value(value: settingsBloc),
        BlocProvider<LogsBloc>.value(value: logsBloc),
        BlocProvider<NightStatsCubit>.value(value: nightStats),
      ],
      child: const MaterialApp(home: AppShell()),
    ));
    await tester.pump();
    clearInteractions(nightStats);
  }

  ClockActive running() => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(const Duration(hours: 5)),
        remaining: const Duration(hours: 3),
      );

  ClockActive ringing() => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(const Duration(hours: 8, minutes: 1)),
        remaining: Duration.zero,
        isRinging: true,
      );

  testWidgets(
      'closing the calendar recalculates the Night stats (a remote day added '
      'there must move the comet at once)', (tester) async {
    await pumpShell(tester);

    // Open the calendar, then close it again.
    await tester.tap(find.bySemanticsLabel('Calendar'));
    await tester.pump(const Duration(milliseconds: 500));
    verifyNever(() => nightStats.refresh()); // nothing changed yet

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => nightStats.refresh()).called(1);
  });

  // The Theme setting: Light applies to the Calendar and Settings only. The
  // home scene never changes.
  group('the Light theme', () {
    AppPalette palette(WidgetTester tester, Type screen) =>
        AppPalette.of(tester.element(find.byType(screen)));

    testWidgets('makes Settings light, not the home scene', (tester) async {
      await pumpShell(tester, themeMode: AppThemeMode.light);
      expect(palette(tester, HomeScreen).isLight, isFalse);

      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(palette(tester, SettingsScreen).isLight, isTrue);
    });

    testWidgets('makes the Calendar light', (tester) async {
      await pumpShell(tester, themeMode: AppThemeMode.light);

      await tester.tap(find.bySemanticsLabel('Calendar'));
      // A new page is laid out off screen for a frame before it shows.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(palette(tester, CalendarScreen).isLight, isTrue);
    });

    testWidgets('Dark leaves every screen dark', (tester) async {
      await pumpShell(tester);

      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(palette(tester, SettingsScreen).isLight, isFalse);
    });
  });

  group('Settings', () {
    testWidgets('the back button returns to the home scene', (tester) async {
      await pumpShell(tester);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    group('the bonus balance', () {
      Future<void> openSettings(WidgetTester tester) async {
        await tester.tap(find.bySemanticsLabel('Settings'));
        await tester.pump(const Duration(milliseconds: 500));
        // The cubit starts reading the bank as the screen first builds; one
        // more frame shows what it read.
        await tester.pump(const Duration(milliseconds: 100));
      }

      // The row asks "are you sure?" first; Continue opens the editor.
      Future<void> tapRowAndContinue(WidgetTester tester) async {
        await tester.tap(find.text('Adjust bonus balance'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Continue'));
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> openBankDialog(WidgetTester tester) async {
        await openSettings(tester);
        await tapRowAndContinue(tester);
      }

      testWidgets('the editor opens on the real balance', (tester) async {
        await pumpShell(tester, bankStart: const Duration(hours: 4, minutes: 20));
        await openBankDialog(tester);

        final fields =
            tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(fields[0].controller!.text, '4');
        expect(fields[1].controller!.text, '20');
      });

      testWidgets('can be set from Settings: it is stored', (tester) async {
        await pumpShell(tester, bankStart: const Duration(hours: 1));
        await openBankDialog(tester);

        await tester.enterText(find.byType(TextField).at(0), '6');
        await tester.enterText(find.byType(TextField).at(1), '45');
        await tester.pump();
        await tester.tap(find.text('Set'));
        await tester.pump(const Duration(milliseconds: 500));

        // No logs here, so the balance IS the starting balance.
        expect(bank.start, const Duration(hours: 6, minutes: 45));
      });

      testWidgets('can be overdrawn', (tester) async {
        await pumpShell(tester);
        await openBankDialog(tester);

        await tester.tap(find.text('Overdrawn'));
        await tester.enterText(find.byType(TextField).at(0), '2');
        await tester.pump();
        await tester.tap(find.text('Set'));
        await tester.pump(const Duration(milliseconds: 500));

        expect(bank.start, const Duration(hours: -2));
      });

      testWidgets('Set without a change and Cancel leave the bank alone',
          (tester) async {
        await pumpShell(tester, bankStart: const Duration(hours: 3));
        await openBankDialog(tester);

        await tester.tap(find.text('Set')); // nothing changed
        await tester.pump(const Duration(milliseconds: 500));
        expect(bank.start, const Duration(hours: 3));

        await tapRowAndContinue(tester);
        await tester.enterText(find.byType(TextField).at(0), '9');
        await tester.pump();
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(bank.start, const Duration(hours: 3));
      });
    });

    group('the alarm sound switch', () {
      Future<void> openSettings(WidgetTester tester) async {
        await tester.tap(find.bySemanticsLabel('Settings'));
        await tester.pump(const Duration(milliseconds: 500));
      }

      bool switchIsOn(WidgetTester tester) =>
          tester.widget<Switch>(find.byType(Switch)).value;

      testWidgets('shows the Alarm button\'s setting when no shift runs',
          (tester) async {
        await pumpShell(tester,
            initial: ClockIdle(
                currentTime: DateTime(2026, 11, 24, 9), alarmEnabled: true));
        await openSettings(tester);
        expect(switchIsOn(tester), isTrue);
      });

      testWidgets('shows the setting of the running shift', (tester) async {
        await pumpShell(
          tester,
          initial: ClockActive(
            currentTime: DateTime.now(),
            clockedInAt: DateTime.now().subtract(const Duration(hours: 5)),
            remaining: const Duration(hours: 3),
            alarmEnabled: true,
          ),
        );
        await openSettings(tester);
        expect(switchIsOn(tester), isTrue);
      });

      testWidgets('flipping it sends the same event the Alarm button does',
          (tester) async {
        await pumpShell(tester); // off
        await openSettings(tester);

        await tester.tap(find.byType(Switch));
        await tester.pump();

        final event = verify(() => clockBloc.add(captureAny(that: isA<AlarmToggled>())))
            .captured
            .single as AlarmToggled;
        expect(event.enabled, isTrue);
      });

      testWidgets('follows the clock: it moves when the alarm is switched '
          'elsewhere', (tester) async {
        await pumpShell(tester);
        await openSettings(tester);
        expect(switchIsOn(tester), isFalse);

        emit(ClockIdle(
            currentTime: DateTime(2026, 11, 24, 9), alarmEnabled: true));
        await tester.pump();

        expect(switchIsOn(tester), isTrue);
      });
    });

    testWidgets('the system back gesture closes it instead of the app',
        (tester) async {
      await pumpShell(tester);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SettingsScreen), findsOneWidget);

      // `true` means the app handled it; `false` would let the app exit.
      final handled = await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));

      expect(handled, isTrue);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('an alarm that rings', () {
    testWidgets('no separate ringing page opens: the home scene has the '
        '"Stop alarm" sign', (tester) async {
      await pumpShell(tester, initial: running());
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Stop alarm'), findsNothing);

      emit(ringing());
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Stop alarm'), findsOneWidget);
    });

    testWidgets('it brings the home scene to the front: the calendar closes',
        (tester) async {
      await pumpShell(tester, initial: running());
      await tester.tap(find.bySemanticsLabel('Calendar'));
      // A new page is laid out off screen for a frame before it shows.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CalendarScreen), findsOneWidget);

      emit(ringing());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(CalendarScreen), findsNothing);
      expect(find.text('Stop alarm'), findsOneWidget);
      // Closing the calendar still recalculates the Night stats.
      verify(() => nightStats.refresh()).called(greaterThanOrEqualTo(1));
    });

    testWidgets('it closes Settings too', (tester) async {
      await pumpShell(tester, initial: running());
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Stop alarm'), findsNothing);

      emit(ringing());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.text('Stop alarm'), findsOneWidget);
    });

    testWidgets('a ring that was already going does not close pages again',
        (tester) async {
      await pumpShell(tester, initial: ringing());
      expect(find.text('Stop alarm'), findsOneWidget);

      // Open Settings while it rings: later ticks of the same ring (the bloc
      // reports every second) must not slam it shut.
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump(const Duration(milliseconds: 500));
      emit(ringing());
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
