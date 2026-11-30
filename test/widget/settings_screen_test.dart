import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/features/logs/bloc/logs_bloc.dart';
import 'package:clock_app/features/settings/bloc/bank_balance_cubit.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:clock_app/features/settings/screens/settings_screen.dart';
import 'package:clock_app/features/settings/widgets/day_count_editor.dart';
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

  Future<void> pumpSettings(
    WidgetTester tester, {
    Size size = const Size(360, 740),
    bool is12Hour = true,
    int vacationDays = 22,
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
    when(() => settingsBloc.state).thenReturn(SettingsLoaded(
      accentColor: accent,
      is12HourFormat: is12Hour,
      alarmDelayMinutes: 15,
      annualVacationDays: vacationDays,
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
          child: SettingsScreen(onBack: () => backTaps++),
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
      expect(find.text('2h 3m'), findsOneWidget);
    });

    testWidgets('the bonus row shows an overdrawn balance with a minus',
        (tester) async {
      await pumpSettings(tester, bank: const Duration(minutes: -90));
      expect(find.text('−1h 30m'), findsOneWidget);
    });

    testWidgets('has no bottom nav bar', (tester) async {
      await pumpSettings(tester);
      expect(find.byType(AppNavBar), findsNothing);
    });

    testWidgets('the glass back button leaves Settings', (tester) async {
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

    testWidgets('it does not overflow on a small phone', (tester) async {
      await pumpSettings(tester, size: const Size(320, 480));
      expect(tester.takeException(), isNull);
      // The delete button stays reachable at the bottom.
      expect(find.text('Delete all Logs'), findsOneWidget);
    });

    testWidgets('a long overdrawn balance fits beside its label on a narrow '
        'phone', (tester) async {
      await pumpSettings(
        tester,
        size: const Size(320, 640),
        bank: const Duration(hours: -123, minutes: -45),
      );
      expect(find.text('−123h 45m'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the vacation days per year dialog', () {
    Future<void> openDialog(WidgetTester tester) async {
      // On a small phone the row is below the fold.
      final row = find.byIcon(Icons.beach_access_outlined);
      await tester.ensureVisible(row);
      await tester.pump();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    Future<int> setAndRead(WidgetTester tester) async {
      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      return verify(() => settingsBloc
              .add(captureAny(that: isA<VacationDaysChanged>())))
          .captured
          .whereType<VacationDaysChanged>()
          .single
          .days;
    }

    testWidgets('+ and - change it one day at a time; Set sends the number',
        (tester) async {
      await pumpSettings(tester, vacationDays: 22);
      await openDialog(tester);

      await tester.tap(find.bySemanticsLabel('One day more'));
      await tester.tap(find.bySemanticsLabel('One day more'));
      await tester.tap(find.bySemanticsLabel('One day less'));
      await tester.pump();

      expect(await setAndRead(tester), 23);
    });

    testWidgets('the slider picks a number too', (tester) async {
      await pumpSettings(tester, vacationDays: 22);
      await openDialog(tester);

      final box = tester.getRect(find.byType(Slider));
      // Right end of the track = the most days.
      await tester.tapAt(Offset(box.right - 1, box.center.dy));
      await tester.pump();

      expect(await setAndRead(tester), AppConstants.maxAnnualVacationDays);
    });

    testWidgets('Cancel sends nothing', (tester) async {
      await pumpSettings(tester, vacationDays: 22);
      await openDialog(tester);
      await tester.tap(find.bySemanticsLabel('One day more'));
      await tester.pump();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      verifyNever(
          () => settingsBloc.add(any(that: isA<VacationDaysChanged>())));
    });

    testWidgets('Set with nothing changed sends the number it opened on',
        (tester) async {
      await pumpSettings(tester, vacationDays: 25);
      await openDialog(tester);
      expect(await setAndRead(tester), 25);
    });

    testWidgets('the buttons stop at the lowest number', (tester) async {
      await pumpSettings(
          tester, vacationDays: AppConstants.minAnnualVacationDays);
      await openDialog(tester);
      await tester.tap(find.bySemanticsLabel('One day less'));
      await tester.pump();
      expect(await setAndRead(tester), AppConstants.minAnnualVacationDays);
    });

    testWidgets('the buttons stop at the highest number', (tester) async {
      await pumpSettings(
          tester, vacationDays: AppConstants.maxAnnualVacationDays);
      await openDialog(tester);
      await tester.tap(find.bySemanticsLabel('One day more'));
      await tester.pump();
      expect(await setAndRead(tester), AppConstants.maxAnnualVacationDays);
    });

    testWidgets('it fits a narrow phone', (tester) async {
      await pumpSettings(tester, size: const Size(320, 480), vacationDays: 60);
      await openDialog(tester);
      expect(find.byType(VacationDaysEditor), findsOneWidget); // it opened
      expect(tester.takeException(), isNull);
    });
  });

  group('the bonus balance dialog', () {
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.text('Adjust bonus balance'));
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

      expect(find.byType(TextField), findsNothing);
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
    testWidgets('asks first, and Cancel deletes nothing', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Delete all Logs'));
      await tester.pumpAndSettle();

      expect(find.text('Delete all logs?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      verifyNever(() => logsBloc.add(any()));
      expect(find.text('Delete all logs?'), findsNothing);
    });

    testWidgets('confirming deletes every log', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Delete all Logs'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      verify(() => logsBloc.add(any(that: isA<LogsDeleteAllRequested>())))
          .called(1);
      expect(find.text('Delete all logs?'), findsNothing);
    });
  });
}
