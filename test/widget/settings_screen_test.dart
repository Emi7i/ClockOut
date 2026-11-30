import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/domain/entities/app_theme_mode.dart';
import 'package:clock_app/features/logs/bloc/logs_bloc.dart';
import 'package:clock_app/features/settings/bloc/bank_balance_cubit.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:clock_app/features/settings/screens/settings_screen.dart';
import 'package:clock_app/features/settings/widgets/day_count_editor.dart';
import 'package:clock_app/features/settings/widgets/delete_logs_button.dart';
import 'package:clock_app/features/settings/widgets/settings_dialog.dart';
import 'package:clock_app/features/settings/widgets/settings_row.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockLogsBloc extends MockBloc<LogsEvent, LogsState>
    implements LogsBloc {}

class _MockBankCubit extends MockCubit<BankBalanceState>
    implements BankBalanceCubit {}

void main() {
  const accent = Color(0xFF3685DF);

  setUpAll(() {
    registerFallbackValue(const SettingsStarted());
    registerFallbackValue(const LogsStarted());
    registerFallbackValue(Duration.zero);
  });

  late _MockSettingsBloc settingsBloc;
  late _MockLogsBloc logsBloc;
  late _MockBankCubit bankCubit;
  late int backTaps;
  // What the alarm sound switch reported, in order.
  late List<bool> alarmSoundChanges;

  Future<void> pumpSettings(
    WidgetTester tester, {
    Size size = const Size(360, 740),
    bool is12Hour = true,
    int vacationDays = 22,
    int remoteDays = 1,
    bool alarmSound = false,
    AppThemeMode themeMode = AppThemeMode.dark,
    // The bonus balance; `null` = not read yet.
    Duration? bank = const Duration(hours: 2, minutes: 3),
  }) async {
    // Real fonts: the placeholder font is wide and fakes overflow errors.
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
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    settingsBloc = _MockSettingsBloc();
    logsBloc = _MockLogsBloc();
    backTaps = 0;
    alarmSoundChanges = [];
    when(() => settingsBloc.state).thenReturn(SettingsLoaded(
      accentColor: accent,
      is12HourFormat: is12Hour,
      alarmDelayMinutes: 15,
      annualVacationDays: vacationDays,
      remoteDaysPerWeek: remoteDays,
      themeMode: themeMode,
    ));
    when(() => logsBloc.state).thenReturn(const LogsLoading());
    bankCubit = _MockBankCubit();
    when(() => bankCubit.state).thenReturn(BankBalanceState(bank));
    when(() => bankCubit.adjustTo(any())).thenAnswer((_) async {});

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider<SettingsBloc>.value(value: settingsBloc),
        BlocProvider<LogsBloc>.value(value: logsBloc),
      ],
      child: MaterialApp(
        theme: ThemeData(colorScheme: const ColorScheme.dark(primary: accent)),
        // As in the app: the bank cubit is provided by the shell around the
        // screen, i.e. INSIDE the route, which dialogs are not part of.
        home: BlocProvider<BankBalanceCubit>.value(
          value: bankCubit,
          child: SettingsScreen(
            onBack: () => backTaps++,
            alarmSoundEnabled: alarmSound,
            onAlarmSoundChanged: alarmSoundChanges.add,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('SettingsScreen', () {
    testWidgets('has the title, its rows and the delete button',
        (tester) async {
      await pumpSettings(tester);

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Pick accent Color'), findsOneWidget);
      expect(find.text('Pick clock format'), findsOneWidget);
      expect(find.text('Pick time delay'), findsOneWidget);
      expect(find.text('Adjust bonus balance'), findsOneWidget);
      expect(find.text('Fix delayed alerts'), findsOneWidget);
      expect(find.text('Delete all Logs'), findsOneWidget);
      // The current values sit at the right of their rows.
      expect(find.text('12h'), findsOneWidget);
      expect(find.text('+ 15m'), findsOneWidget);
    });

    testWidgets('has no bottom nav bar', (tester) async {
      await pumpSettings(tester);
      expect(find.byType(AppNavBar), findsNothing);
    });

    testWidgets('the back chevron leaves Settings', (tester) async {
      await pumpSettings(tester);
      expect(find.bySemanticsLabel('Back'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      expect(backTaps, 1);
    });

    testWidgets('the back button is a 48 px target', (tester) async {
      await pumpSettings(tester, size: const Size(360, 740));
      final size = tester.getSize(find.bySemanticsLabel('Back'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('the clock format row switches 12h / 24h', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Pick clock format'));

      verify(() => settingsBloc.add(any(that: isA<ClockFormatToggled>())))
          .called(1);
    });

    testWidgets('it shows 24h when the clock is 24 hour', (tester) async {
      await pumpSettings(tester, is12Hour: false);
      expect(find.text('24h'), findsOneWidget);
      expect(find.text('12h'), findsNothing);
    });

    testWidgets('lays the cards out as in the Figma mock', (tester) async {
      // The mock's frame is 369 wide, where one design px is one dp.
      await pumpSettings(tester, size: const Size(369, 755));

      final cards = find.byType(SettingsRow);
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      expect(first.left, 35);
      expect(first.top, 128);
      expect(first.size, const Size(300, 64));
      expect(second.top - first.bottom, 11);

      // The delete button lines up with the cards.
      final delete = tester.getRect(find.byType(DeleteLogsButton));
      expect(delete.left, 35);
      expect(delete.size, const Size(300, 64));
    });

    testWidgets('it does not overflow on a small phone', (tester) async {
      await pumpSettings(tester, size: const Size(320, 480));
      expect(tester.takeException(), isNull);
      // The delete button stays reachable at the bottom.
      expect(find.text('Delete all Logs'), findsOneWidget);
    });
  });

  // The vacation and the remote dialogs are the same editor with other limits
  // and another event; both get the same behaviour tests.
  void dayCountDialogTests<E extends SettingsEvent>({
    required String name,
    required IconData icon,
    required int min,
    required int max,
    required int start,
    required int Function(E) daysOf,
    required Future<void> Function(WidgetTester, {Size size, int days}) pump,
  }) {
    group('the $name dialog', () {
      Future<void> openDialog(WidgetTester tester) async {
        // On a small phone the row is below the fold.
        final row = find.byIcon(icon);
        await tester.ensureVisible(row);
        await tester.pump();
        await tester.tap(row);
        await tester.pumpAndSettle();
      }

      Future<int> setAndRead(WidgetTester tester) async {
        await tester.tap(find.text('Set'));
        await tester.pumpAndSettle();
        return daysOf(verify(() =>
                settingsBloc.add(captureAny(that: isA<E>()))).captured
            .whereType<E>()
            .single);
      }

      testWidgets('+ and - change it one day at a time; Set sends the number',
          (tester) async {
        await pump(tester, days: start);
        await openDialog(tester);

        await tester.tap(find.bySemanticsLabel('One day more'));
        await tester.tap(find.bySemanticsLabel('One day more'));
        await tester.tap(find.bySemanticsLabel('One day less'));
        await tester.pump();

        expect(await setAndRead(tester), start + 1);
      });

      testWidgets('the slider picks a number too', (tester) async {
        await pump(tester, days: start);
        await openDialog(tester);

        final box = tester.getRect(find.byType(Slider));
        // Right end of the track = the most days.
        await tester.tapAt(Offset(box.right - 1, box.center.dy));
        await tester.pump();

        expect(await setAndRead(tester), max);
      });

      testWidgets('Cancel sends nothing', (tester) async {
        await pump(tester, days: start);
        await openDialog(tester);
        await tester.tap(find.bySemanticsLabel('One day more'));
        await tester.pump();

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        verifyNever(() => settingsBloc.add(any(that: isA<E>())));
      });

      testWidgets('Set with nothing changed sends the number it opened on',
          (tester) async {
        await pump(tester, days: start);
        await openDialog(tester);
        expect(await setAndRead(tester), start);
      });

      testWidgets('the buttons stop at the lowest number', (tester) async {
        await pump(tester, days: min);
        await openDialog(tester);
        await tester.tap(find.bySemanticsLabel('One day less'));
        await tester.pump();
        expect(await setAndRead(tester), min);
      });

      testWidgets('the buttons stop at the highest number', (tester) async {
        await pump(tester, days: max);
        await openDialog(tester);
        await tester.tap(find.bySemanticsLabel('One day more'));
        await tester.pump();
        expect(await setAndRead(tester), max);
      });

      testWidgets('it fits a narrow phone', (tester) async {
        await pump(tester, size: const Size(320, 480), days: max);
        await openDialog(tester);
        expect(find.byType(DayCountEditor), findsOneWidget); // it opened
        expect(tester.takeException(), isNull);
      });
    });
  }

  dayCountDialogTests<VacationDaysChanged>(
    name: 'vacation days per year',
    icon: Icons.beach_access_outlined,
    min: AppConstants.minAnnualVacationDays,
    max: AppConstants.maxAnnualVacationDays,
    start: 22,
    daysOf: (e) => e.days,
    pump: (tester, {size = const Size(360, 740), days = 22}) =>
        pumpSettings(tester, size: size, vacationDays: days),
  );

  dayCountDialogTests<RemoteDaysChanged>(
    name: 'remote days per week',
    icon: Icons.home_work_outlined,
    min: AppConstants.minRemoteDaysPerWeek,
    max: AppConstants.maxRemoteDaysPerWeek,
    start: 3,
    daysOf: (e) => e.days,
    pump: (tester, {size = const Size(360, 740), days = 3}) =>
        pumpSettings(tester, size: size, remoteDays: days),
  );

  group('the bonus balance dialog', () {
    // The row first asks "are you sure?"; Continue then opens the editor.
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.text('Adjust bonus balance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    TextField field(WidgetTester tester, int i) =>
        tester.widgetList<TextField>(find.byType(TextField)).elementAt(i);

    Future<void> type(WidgetTester tester,
        {String? hours, String? minutes}) async {
      if (hours != null) {
        await tester.enterText(find.byType(TextField).at(0), hours);
      }
      if (minutes != null) {
        await tester.enterText(find.byType(TextField).at(1), minutes);
      }
      await tester.pump();
    }

    Duration saved(WidgetTester tester) =>
        verify(() => bankCubit.adjustTo(captureAny())).captured.single
            as Duration;

    testWidgets('opens with the current balance filled in', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      expect(find.text('Adjust bonus balance'), findsNWidgets(2)); // row + title
      expect(find.text('Now: 2 hours 3 minutes'), findsOneWidget);
      // The big line is what the balance WILL be: still the current one.
      expect(find.text('2 hours 3 minutes'), findsOneWidget);
      expect(field(tester, 0).controller!.text, '2');
      expect(field(tester, 1).controller!.text, '3');
    });

    testWidgets('typing hours and minutes sets the balance to that',
        (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      await type(tester, hours: '5', minutes: '30');
      expect(find.text('5 hours 30 minutes'), findsOneWidget);

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();

      expect(saved(tester), const Duration(hours: 5, minutes: 30));
      expect(find.text('Now: 2 hours 3 minutes'), findsNothing); // closed
    });

    testWidgets('minutes over 59 roll into hours, and the preview says so',
        (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      await type(tester, hours: '2', minutes: '90');

      expect(find.text('3 hours 30 minutes'), findsOneWidget);
      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(saved(tester), const Duration(hours: 3, minutes: 30));
    });

    testWidgets('Overdrawn makes the wanted balance negative', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      await tester.tap(find.text('Overdrawn'));
      await tester.pump();
      expect(find.text('−2 hours 3 minutes'), findsOneWidget);

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(saved(tester), const Duration(hours: -2, minutes: -3));
    });

    testWidgets('an overdrawn bank opens with Overdrawn picked and its size '
        'in the fields', (tester) async {
      await pumpSettings(tester, bank: const Duration(minutes: -90));
      await openDialog(tester);

      expect(field(tester, 0).controller!.text, '1');
      expect(field(tester, 1).controller!.text, '30');
      expect(find.text('Now: −1 hour 30 minutes'), findsOneWidget);
      // The big line (what the balance will be) is still the negative one: the
      // sign was picked for it, not left on Bonus.
      expect(find.text('−1 hour 30 minutes'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Overdrawn')),
        matchesSemantics(
          label: 'Overdrawn',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasEnabledState: false,
        ),
      );

      // Bonus switches it positive again.
      await tester.tap(find.text('Bonus'));
      await tester.pump();
      expect(find.text('1 hour 30 minutes'), findsOneWidget);
      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(saved(tester), const Duration(hours: 1, minutes: 30));
    });

    testWidgets('emptied fields count as zero', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      await type(tester, hours: '', minutes: '');

      expect(find.text('0 minutes'), findsOneWidget);
      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(saved(tester), Duration.zero);
    });

    testWidgets('only digits can be typed', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);

      await type(tester, hours: '1a-2');

      expect(field(tester, 0).controller!.text, '12');
    });

    testWidgets('Set without touching anything asks for the balance it '
        'already has (so nothing is written)', (tester) async {
      await pumpSettings(tester, bank: const Duration(hours: 4, minutes: 10));
      await openDialog(tester);

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();

      expect(saved(tester), const Duration(hours: 4, minutes: 10));
    });

    testWidgets('Cancel closes it and changes nothing', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);
      await type(tester, hours: '9');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(() => bankCubit.adjustTo(any()));
      expect(find.text('Now: 2 hours 3 minutes'), findsNothing);
    });

    testWidgets('it does nothing while the balance is still being read',
        (tester) async {
      await pumpSettings(tester, bank: null);
      await tester.tap(find.text('Adjust bonus balance'));
      await tester.pumpAndSettle();

      // Neither the warning nor the editor.
      expect(find.byType(SettingsDialog), findsNothing);
    });

    group('the warning before it', () {
      Future<void> tapRow(WidgetTester tester) async {
        await tester.tap(find.text('Adjust bonus balance'));
        await tester.pumpAndSettle();
      }

      testWidgets('comes first: nothing can be typed until it is confirmed',
          (tester) async {
        await pumpSettings(tester);
        await tapRow(tester);

        expect(find.byType(SettingsDialog), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        verifyNever(() => bankCubit.adjustTo(any()));
      });

      testWidgets('Continue closes it and opens the editor', (tester) async {
        await pumpSettings(tester);
        await tapRow(tester);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Only the editor is left (two boxes), the warning is gone.
        expect(find.byType(SettingsDialog), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(2));
        verifyNever(() => bankCubit.adjustTo(any()));
      });

      testWidgets('Cancel closes it and the editor never opens',
          (tester) async {
        await pumpSettings(tester);
        await tapRow(tester);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsDialog), findsNothing);
        expect(find.byType(TextField), findsNothing);
        verifyNever(() => bankCubit.adjustTo(any()));
      });

      testWidgets('tapping outside it counts as Cancel', (tester) async {
        await pumpSettings(tester);
        await tapRow(tester);

        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsDialog), findsNothing);
        expect(find.byType(TextField), findsNothing);
      });

      testWidgets('it fits a narrow phone', (tester) async {
        await pumpSettings(tester, size: const Size(320, 480));
        final row = find.text('Adjust bonus balance');
        await tester.ensureVisible(row);
        await tester.pump();
        await tapRow(tester);

        expect(find.byType(SettingsDialog), findsOneWidget); // it opened
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('it fits a narrow phone with a long overdrawn balance',
        (tester) async {
      await pumpSettings(
        tester,
        size: const Size(320, 640),
        bank: const Duration(hours: -123, minutes: -45),
      );
      await openDialog(tester);

      expect(find.text('Now: −123 hours 45 minutes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the theme dropdown', () {
    final dropdown = find.byType(PopupMenuButton<AppThemeMode>);

    PopupMenuButton<AppThemeMode> theDropdown(WidgetTester tester) =>
        tester.widget<PopupMenuButton<AppThemeMode>>(dropdown);

    // The menu's entry for a theme.
    Finder entry(AppThemeMode mode) => find.byWidgetPredicate(
        (w) => w is PopupMenuItem<AppThemeMode> && w.value == mode);

    testWidgets('is in the UI section, after the clock format', (tester) async {
      await pumpSettings(tester);
      final cards = find.byType(SettingsRow);
      final clock = tester.getRect(cards.at(1));
      final theme = tester.getRect(find.ancestor(
          of: dropdown, matching: find.byType(SettingsRow)));
      expect(theme.top, greaterThan(clock.bottom));
      // ...and above the first card of the next section.
      expect(theme.bottom, lessThan(tester.getRect(cards.at(3)).top));
    });

    testWidgets('opens on the theme that is saved', (tester) async {
      await pumpSettings(tester, themeMode: AppThemeMode.light);
      expect(theDropdown(tester).initialValue, AppThemeMode.light);

      await pumpSettings(tester, themeMode: AppThemeMode.dark);
      expect(theDropdown(tester).initialValue, AppThemeMode.dark);
    });

    testWidgets('lists Light and Dark', (tester) async {
      await pumpSettings(tester);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      expect(entry(AppThemeMode.light), findsOneWidget);
      expect(entry(AppThemeMode.dark), findsOneWidget);
    });

    testWidgets('picking Light sends it to the settings bloc', (tester) async {
      await pumpSettings(tester, themeMode: AppThemeMode.dark);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(entry(AppThemeMode.light));
      await tester.pumpAndSettle();

      final event = verify(() => settingsBloc.add(captureAny())).captured.single;
      expect(event, isA<ThemeModeChanged>());
      expect((event as ThemeModeChanged).mode, AppThemeMode.light);
    });

    testWidgets('tapping the card itself opens the menu too', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.byIcon(Icons.brightness_6_outlined));
      await tester.pumpAndSettle();

      expect(entry(AppThemeMode.dark), findsOneWidget);
      verifyNever(() => settingsBloc.add(any()));
    });

    testWidgets('closing the menu without picking changes nothing',
        (tester) async {
      await pumpSettings(tester);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(2, 2)); // outside the menu
      await tester.pumpAndSettle();

      expect(entry(AppThemeMode.light), findsNothing);
      verifyNever(() => settingsBloc.add(any()));
    });

    testWidgets('fits a narrow phone', (tester) async {
      await pumpSettings(tester, size: const Size(320, 480));
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      expect(entry(AppThemeMode.light), findsOneWidget); // it opened
      expect(tester.takeException(), isNull);
    });
  });

  group('the alarm sound switch', () {
    Switch theSwitch(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch));

    Future<void> showRow(WidgetTester tester) async {
      // On a small phone the row is below the fold.
      await tester.ensureVisible(find.byIcon(Icons.volume_up_outlined));
      await tester.pump();
    }

    testWidgets('shows whether the alarm sound is off', (tester) async {
      await pumpSettings(tester, alarmSound: false);
      expect(theSwitch(tester).value, isFalse);
    });

    testWidgets('shows whether the alarm sound is on', (tester) async {
      await pumpSettings(tester, alarmSound: true);
      expect(theSwitch(tester).value, isTrue);
    });

    testWidgets('tapping the row asks for the opposite', (tester) async {
      await pumpSettings(tester, alarmSound: false);
      await tester.tap(find.byIcon(Icons.volume_up_outlined));
      expect(alarmSoundChanges, [true]);
    });

    testWidgets('tapping the row of a switch that is on turns it off',
        (tester) async {
      await pumpSettings(tester, alarmSound: true);
      await tester.tap(find.byIcon(Icons.volume_up_outlined));
      expect(alarmSoundChanges, [false]);
    });

    testWidgets('flipping the switch itself asks for the opposite too',
        (tester) async {
      await pumpSettings(tester, alarmSound: false);
      await tester.tap(find.byType(Switch));
      expect(alarmSoundChanges, [true]);
    });

    testWidgets('is not a settings-bloc setting: nothing is sent to it',
        (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.byIcon(Icons.volume_up_outlined));
      verifyNever(() => settingsBloc.add(any()));
    });

    testWidgets('fits a narrow phone', (tester) async {
      await pumpSettings(tester, size: const Size(320, 480), alarmSound: true);
      await showRow(tester);
      expect(find.byType(Switch), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the alarm delay dialog', () {
    testWidgets('Set saves the chosen delay', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Pick time delay'));
      await tester.pumpAndSettle();

      expect(find.text('Alarm delay'), findsOneWidget);
      expect(find.text('15 minutes'), findsOneWidget);

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();

      final event = verify(() => settingsBloc.add(captureAny())).captured.single;
      expect(event, isA<TimeDelayChanged>());
      expect((event as TimeDelayChanged).minutes, 15);
      expect(find.text('Alarm delay'), findsNothing);
    });

    testWidgets('Cancel closes it and saves nothing', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Pick time delay'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(() => settingsBloc.add(any()));
      expect(find.text('Alarm delay'), findsNothing);
    });
  });

  group('the accent colour dialog', () {
    testWidgets('fits a narrow phone and Save sends the colour',
        (tester) async {
      await pumpSettings(tester, size: const Size(320, 640));
      await tester.tap(find.text('Pick accent Color'));
      await tester.pumpAndSettle();

      expect(find.text('Pick accent color'), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      // The hex code of the colour being picked, as plain text.
      expect(find.text('#3685DF'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final event = verify(() => settingsBloc.add(captureAny())).captured.single;
      expect(event, isA<AccentColorChanged>());
      expect((event as AccentColorChanged).color, accent);
    });
  });

  group('delete all logs', () {
    // The button is the last item of the list, below the fold on most phones.
    Future<void> tapDelete(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(DeleteLogsButton));
      await tester.pump();
      await tester.tap(find.byType(DeleteLogsButton));
    }

    testWidgets('asks first, and Cancel deletes nothing', (tester) async {
      await pumpSettings(tester);
      await tapDelete(tester);
      await tester.pumpAndSettle();

      expect(find.text('Delete all logs?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(() => logsBloc.add(any()));
      expect(find.text('Delete all logs?'), findsNothing);
    });

    testWidgets('confirming deletes every log', (tester) async {
      await pumpSettings(tester);
      await tapDelete(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      verify(() => logsBloc.add(any(that: isA<LogsDeleteAllRequested>())))
          .called(1);
      expect(find.text('Delete all logs?'), findsNothing);
    });
  });
}
