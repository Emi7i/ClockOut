import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/features/calendar/bloc/calendar_bloc.dart';
import 'package:clock_app/features/calendar/screens/calendar_screen.dart';
import 'package:clock_app/features/calendar/widgets/add_log_button.dart';
import 'package:clock_app/features/calendar/widgets/bank_ring.dart';
import 'package:clock_app/core/utils/month_grid.dart';
import 'package:clock_app/features/calendar/widgets/calendar_handle.dart';
import 'package:clock_app/features/calendar/widgets/calendar_header.dart';
import 'package:clock_app/features/calendar/widgets/confirm_delete_logs_dialog.dart';
import 'package:clock_app/features/calendar/widgets/day_cell.dart';
import 'package:clock_app/features/calendar/widgets/end_of_month.dart';
import 'package:clock_app/features/calendar/widgets/month_year_picker_dialog.dart';
import 'package:clock_app/features/calendar/widgets/log_editor_popup.dart';
import 'package:clock_app/features/calendar/widgets/log_type_slider.dart';
import 'package:clock_app/features/calendar/widgets/month_pager.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_fonts.dart';
import '../helpers/memory_bank_repository.dart';

class _MockGetLogs extends Mock implements GetLogsUseCase {}

class _MockLogRepository extends Mock implements LogRepository {}

class _FakeLogEntry extends Fake implements LogEntry {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeLogEntry()));

  late _MockGetLogs getLogs;
  late _MockLogRepository repository;
  late _MockSettingsBloc settingsBloc;

  setUp(() {
    getLogs = _MockGetLogs();
    repository = _MockLogRepository();
    settingsBloc = _MockSettingsBloc();
    when(() => settingsBloc.state).thenReturn(const SettingsLoaded(
      accentColor: Color(0xFF3685DF),
      is12HourFormat: true,
      alarmDelayMinutes: 15,
    ));
    // A log on every weekday of November 2026 so the agenda must scroll.
    when(() => getLogs()).thenAnswer((_) async => [
          for (var d = 1; d <= 30; d++)
            LogEntry(
              date: DateTime(2026, 11, d),
              bonusTime: const Duration(minutes: 30),
              userEdited: false,
              clockedInTime: DateTime(2026, 11, d, 7),
              clockedOutTime: DateTime(2026, 11, d, 15, 30),
              onlineWork: false,
            ),
        ]);
  });

  Future<void> pumpScreen(WidgetTester tester,
      {Widget home = const CalendarScreen()}) async {
    await tester.runAsync(loadTestFonts);
    tester.view.physicalSize = const Size(369 * 3, 755 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
          BlocProvider(
        create: (_) =>
            CalendarBloc(
              getLogs: getLogs,
              getStartingBalance: zeroStartingBalance(),
              repository: repository,
              today: DateTime(2026, 11, 23),
            )
              ..add(const CalendarStarted()),
          ),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('the back arrow returns to the screen that opened the calendar',
      (tester) async {
    await pumpScreen(
      tester,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CalendarScreen()),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(CalendarScreen), findsNothing);
  });

  double pagerHeight(WidgetTester tester) =>
      tester.getSize(find.byType(MonthPager)).height;

  testWidgets('dragging the handle up condenses the calendar to one week',
      (tester) async {
    await pumpScreen(tester);
    final expanded = pagerHeight(tester);

    await tester.drag(find.byType(CalendarHandle), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(pagerHeight(tester), lessThan(expanded));
    expect(
      pagerHeight(tester),
      MonthPager.weekdayLabelsHeight + MonthPager.rowHeight,
    );

    await tester.drag(find.byType(CalendarHandle), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(pagerHeight(tester), expanded);
  });

  testWidgets('lists days without logs as No event', (tester) async {
    when(() => getLogs()).thenAnswer((_) async => []);
    await pumpScreen(tester);

    // Today's section is shown even though there are no logs at all.
    expect(find.text('Today · Monday, Nov 23'), findsOneWidget);
    expect(find.text('No event'), findsWidgets);
  });

  testWidgets('swiping to another month lists only that month', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Monday, Nov 23', skipOffstage: false), findsNothing); // today has a prefix

    await tester.drag(find.byType(MonthPager), const Offset(-300, 0));
    await tester.pumpAndSettle();

    expect(find.text('Tuesday, Dec 1', skipOffstage: false), findsOneWidget);
    expect(find.textContaining('Nov', skipOffstage: false), findsNothing);
  });

  testWidgets('a short swipe is enough to change month', (tester) async {
    await pumpScreen(tester);

    // ~25% of the 369px width, well short of the halfway point.
    await tester.drag(find.byType(MonthPager), const Offset(-100, 0));
    await tester.pumpAndSettle();

    expect(find.text('Dec 2026'), findsOneWidget);
  });

  group('edit with the same popup', () {
    LogEntry normalLog({int id = 5}) => LogEntry(
          id: id,
          date: DateTime(2026, 11, 23),
          bonusTime: Duration.zero,
          userEdited: false,
          clockedInTime: DateTime(2026, 11, 23, 7),
          clockedOutTime: DateTime(2026, 11, 23, 15),
          onlineWork: false,
        );

    LogEntry vacationLog() => LogEntry(
          id: 6,
          date: DateTime(2026, 11, 23),
          bonusTime: Duration.zero,
          userEdited: true,
          onlineWork: false,
          vacation: true,
        );

    // Pen buttons are IconButtons; index 0 is the header's menu.
    Finder pen() => find.byType(IconButton).at(1);

    setUp(() {
      when(() => repository.updateLog(any())).thenAnswer((_) async {});
      when(() => repository.deleteLog(any())).thenAnswer((_) async {});
    });

    testWidgets('the pen opens the popup prefilled, as "Edit log" with a trash can',
        (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [normalLog()]);
      await pumpScreen(tester);
      expect(find.byTooltip('Delete log'), findsNothing);

      await tester.tap(pen());
      await tester.pumpAndSettle();

      expect(find.text('Edit log'), findsOneWidget);
      expect(find.text('Add log'), findsNothing);
      expect(find.text('Save'), findsOneWidget);
      expect(find.byTooltip('Delete log'), findsOneWidget);
      expect(find.text('7:00 am'), findsOneWidget); // Time enter, prefilled
      expect(find.text('3:00 pm'), findsOneWidget); // Time leave, prefilled
    });

    testWidgets('adding has no trash can', (tester) async {
      when(() => getLogs()).thenAnswer((_) async => []);
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      expect(find.text('Add log'), findsOneWidget);
      expect(find.byTooltip('Delete log'), findsNothing);
    });

    testWidgets('Save updates the same log (same id)', (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [normalLog(id: 5)]);
      await pumpScreen(tester);
      await tester.tap(pen());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved =
          verify(() => repository.updateLog(captureAny())).captured.single as LogEntry;
      expect(saved.id, 5);
      expect(find.text('Edit log'), findsNothing);
      verifyNever(() => repository.addLog(any()));
    });

    testWidgets('the trash can deletes the log and closes the popup',
        (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [normalLog(id: 5)]);
      await pumpScreen(tester);
      await tester.tap(pen());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete log'));
      await tester.pumpAndSettle();

      verify(() => repository.deleteLog(5)).called(1);
      expect(find.text('Edit log'), findsNothing);
    });

    testWidgets('undo after the trash can brings the log back', (tester) async {
      final stored = [normalLog(id: 5)];
      when(() => getLogs()).thenAnswer((_) async => List.of(stored));
      when(() => repository.deleteLog(any())).thenAnswer((inv) async {
        stored.removeWhere((l) => l.id == inv.positionalArguments.single);
      });
      when(() => repository.addLog(any())).thenAnswer((inv) async {
        stored.add(inv.positionalArguments.single as LogEntry);
      });
      await pumpScreen(tester);
      await tester.tap(pen());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete log'));
      await tester.pumpAndSettle();
      expect(stored, isEmpty);

      await tester.tap(find.byType(SnackBarAction));
      await tester.pumpAndSettle();

      final restored =
          verify(() => repository.addLog(captureAny())).captured.single as LogEntry;
      expect(restored.id, 5);
      expect(stored.map((l) => l.id), [5]);
    });

    testWidgets('every kind of log has an edit pen', (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [vacationLog()]);
      await pumpScreen(tester);

      expect(find.text('Vacation'), findsOneWidget); // the agenda row title
      expect(pen(), findsOneWidget);

      await tester.tap(pen());
      await tester.pumpAndSettle();
      // A vacation opens straight into the From / To range.
      expect(find.text('From:'), findsOneWidget);
      expect(find.text('To:'), findsOneWidget);
    });
  });

  group('popup layout', () {
    setUp(() => when(() => getLogs()).thenAnswer((_) async => []));

    testWidgets('type sits above the date, and the popup is tall enough',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      final typeY = tester.getTopLeft(find.text('Type:')).dy;
      final dateY = tester.getTopLeft(find.textContaining('/ 2026').first).dy;
      expect(typeY, lessThan(dateY));
      expect(LogEditorPopup.height, greaterThan(216)); // more room for the title
    });

    testWidgets('Vacation swaps the date and times for a From / To range',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      expect(find.text('Time enter:'), findsOneWidget);
      expect(find.text('From:'), findsNothing);

      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();

      expect(find.text('From:'), findsOneWidget);
      expect(find.text('To:'), findsOneWidget);
      expect(find.text('Time enter:'), findsNothing);
      expect(find.text('Time leave:'), findsNothing);
      // Starts as a single day: the selected one.
      expect(find.text('23 / 11 / 2026'), findsNWidgets(2));

      await tester.tap(find.text('Normal'));
      await tester.pumpAndSettle();
      expect(find.text('Time enter:'), findsOneWidget);
      expect(find.text('From:'), findsNothing);
    });

    testWidgets('Remote shows only the date, no time fields', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Remote'));
      await tester.pumpAndSettle();

      expect(find.text('Date:'), findsOneWidget);
      expect(find.text('Time enter:'), findsNothing);
      expect(find.text('Time leave:'), findsNothing);
      expect(find.text('From:'), findsNothing);
    });

    testWidgets('everything in the popup is centered', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      final popup = tester.getCenter(find.byType(LogEditorPopup)).dx;
      for (final finder in [
        find.text('Add log'),
        find.text('Type:'),
        find.byType(LogTypeSlider),
      ]) {
        expect(tester.getCenter(finder).dx, closeTo(popup, 1), reason: '$finder');
      }
    });
  });

  group('add log button', () {
    double plusTurns(WidgetTester tester) =>
        tester
            .widget<RotationTransition>(find.descendant(
              of: find.byType(AddLogButton),
              matching: find.byType(RotationTransition),
            ))
            .turns
            .value;

    Alignment thumbAlignment(WidgetTester tester) =>
        tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).alignment
            as Alignment;

    setUp(() {
      when(() => getLogs()).thenAnswer((_) async => []);
      when(() => repository.addLog(any())).thenAnswer((_) async {});
    });

    testWidgets('the plus turns 180° + 45° and the popup opens, then reverses',
        (tester) async {
      await pumpScreen(tester);
      expect(find.text('Add log'), findsNothing);
      expect(plusTurns(tester), 0);

      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      expect(find.text('Add log'), findsOneWidget);
      expect(plusTurns(tester), 0.625); // 225°

      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      expect(find.text('Add log'), findsNothing);
      expect(plusTurns(tester), 0);
    });

    testWidgets('tapping outside the popup closes it', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(184, 60)); // scrim, above the popup
      await tester.pumpAndSettle();
      expect(find.text('Add log'), findsNothing);
    });

    testWidgets('the slider stops on the keypoint that was tapped',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      expect(thumbAlignment(tester), const Alignment(-1, 0)); // Normal

      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();
      expect(thumbAlignment(tester), const Alignment(1, 0));

      await tester.tap(find.text('Remote'));
      await tester.pumpAndSettle();
      expect(thumbAlignment(tester), const Alignment(0, 0));

      await tester.tap(find.text('Normal'));
      await tester.pumpAndSettle();
      expect(thumbAlignment(tester), const Alignment(-1, 0));
    });

    testWidgets('dragging the slider snaps to a keypoint, never between',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(LogTypeSlider), const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(thumbAlignment(tester), const Alignment(1, 0));
    });

    testWidgets('Add is disabled until a normal log has both times',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      verifyNever(() => repository.addLog(any()));
      expect(find.text('Add log'), findsOneWidget); // still open
    });

    testWidgets('adding a vacation day saves it and closes the popup',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      final saved =
          verify(() => repository.addLog(captureAny())).captured.single as LogEntry;
      expect(saved.type, LogType.vacation);
      expect(saved.date, DateTime(2026, 11, 23));
      expect(find.text('Add log'), findsNothing);
    });

    testWidgets('"Use time from bank" saves the vacation as paid from the bank',
        (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Use time from bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      final saved =
          verify(() => repository.addLog(captureAny())).captured.single as LogEntry;
      expect(saved.usedBank, isTrue);
      expect(saved.bonusTime, const Duration(hours: -8));
    });

    testWidgets('the bank toggle is only offered for vacation', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();
      expect(find.text('Use time from bank'), findsNothing);

      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();
      expect(find.text('Use time from bank'), findsOneWidget);
    });

    testWidgets('a bank vacation says "Used time from bank" in the agenda',
        (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [
            LogEntry.manual(
              type: LogType.vacation,
              day: DateTime(2026, 11, 23),
              shiftDuration: const Duration(hours: 8),
              useBank: true,
            ),
          ]);
      await pumpScreen(tester);

      expect(find.text('Used time from bank'), findsOneWidget);
      // Purple ring on the cat, in the agenda row and in the grid cell.
      expect(
        find.byWidgetPredicate((w) => w is BankRing && w.active),
        findsNWidgets(2),
      );
    });

    testWidgets('no purple ring without the bank', (tester) async {
      await pumpScreen(tester);

      expect(find.byWidgetPredicate((w) => w is BankRing && w.active),
          findsNothing);
    });

    testWidgets('editing a bank vacation shows the toggle already on',
        (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [
            LogEntry.manual(
              id: 1,
              type: LogType.vacation,
              day: DateTime(2026, 11, 23),
              shiftDuration: const Duration(hours: 8),
              useBank: true,
            ),
          ]);
      when(() => repository.updateLog(any())).thenAnswer((_) async {});
      await pumpScreen(tester);
      // Pens are IconButtons; index 0 is the header's menu.
      await tester.tap(find.byType(IconButton).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Use time from bank'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved =
          verify(() => repository.updateLog(captureAny())).captured.single as LogEntry;
      expect(saved.usedBank, isTrue);
    });

    testWidgets('Cancel closes without saving', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Add log'), findsNothing);
      verifyNever(() => repository.addLog(any()));
    });

    testWidgets('a day that already has a log cannot get a second one',
        (tester) async {
      when(() => getLogs()).thenAnswer((_) async => [
            LogEntry(
              date: DateTime(2026, 11, 23),
              bonusTime: Duration.zero,
              userEdited: false,
              onlineWork: true,
            ),
          ]);
      await pumpScreen(tester);
      await tester.tap(find.byType(AddLogButton));
      await tester.pumpAndSettle();

      expect(find.text('A log already exists for this day'), findsOneWidget);
      await tester.tap(find.text('Vacation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      verifyNever(() => repository.addLog(any()));
    });
  });

  testWidgets('tapping a date scrolls the agenda to that date', (tester) async {
    await pumpScreen(tester);
    final scrollable = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    );
    double offset() => tester.state<ScrollableState>(scrollable).position.pixels;

    final before = offset();
    await tester.tap(find.text('3').first); // Nov 3, earlier in the list
    await tester.pumpAndSettle();

    expect(offset(), lessThan(before));
    // The Nov 3 header is now visible in the agenda.
    expect(find.text('Tuesday, Nov 3'), findsOneWidget);
  });

  group('end of month', () {
    Future<void> scrollAgendaToEnd(WidgetTester tester) async {
      await tester.drag(
          find.byType(SingleChildScrollView), const Offset(0, -20000));
      await tester.pumpAndSettle();
    }

    testWidgets('the last day\'s edit pen is clear of the Add button',
        (tester) async {
      await pumpScreen(tester);
      await scrollAgendaToEnd(tester);

      final lastPen = tester.getRect(find.byType(IconButton).last);
      final addButton = tester.getRect(find.byType(AddLogButton));
      expect(lastPen.overlaps(addButton), isFalse);
    });

    testWidgets('the end-of-month art closes the list, below the last day',
        (tester) async {
      await pumpScreen(tester);
      await scrollAgendaToEnd(tester);

      final lastPen = tester.getRect(find.byType(IconButton).last);
      final art = tester.getRect(find.byType(Image));
      final addButton = tester.getRect(find.byType(AddLogButton));
      expect(find.byType(EndOfMonth), findsOneWidget);
      expect(art.top, greaterThan(lastPen.bottom));
      expect(art.center.dx, closeTo(369 / 2, 1)); // in the middle
      expect(art.overlaps(addButton), isFalse);
    });

    testWidgets('scrolling stops at the card, with nothing beneath it',
        (tester) async {
      await pumpScreen(tester);
      await scrollAgendaToEnd(tester);

      final card = tester.getRect(find.byType(EndOfMonth));
      final agenda = tester.getRect(find.byType(SingleChildScrollView));
      expect(card.bottom, closeTo(agenda.bottom, 0.5));
    });

    String artFor(WidgetTester tester) =>
        (tester.widget<Image>(find.descendant(
          of: find.byType(EndOfMonth),
          matching: find.byType(Image),
        )).image as AssetImage)
            .assetName;

    testWidgets('dark theme uses the light-ink art, light theme the dark ink',
        (tester) async {
      await pumpScreen(tester);
      await scrollAgendaToEnd(tester);
      expect(artFor(tester), 'assets/ui/end_of_month_dark.png');

      await pumpScreen(tester,
          home: const ScreenTheme(light: true, child: CalendarScreen()));
      await scrollAgendaToEnd(tester);
      expect(artFor(tester), 'assets/ui/end_of_month.png');
    });
  });

  group('go to today', () {
    CalendarBloc bloc(WidgetTester tester) =>
        tester.element(find.byType(CalendarScreen)).read<CalendarBloc>();

    testWidgets('the menu brings the calendar back to today from afar',
        (tester) async {
      await pumpScreen(tester);
      bloc(tester).add(CalendarMonthChanged(DateTime(2027, 3)));
      bloc(tester).add(CalendarDaySelected(DateTime(2027, 3, 9)));
      await tester.pumpAndSettle();
      expect(bloc(tester).state.visibleMonth, DateTime(2027, 3));

      await tester.tap(find.byKey(CalendarHeader.moreKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CalendarHeader.goToTodayKey));
      await tester.pumpAndSettle();

      expect(bloc(tester).state.visibleMonth, DateTime(2026, 11));
      expect(bloc(tester).state.selectedDay, DateTime(2026, 11, 23));
      final today = find.byWidgetPredicate(
        (w) =>
            w is DayCell &&
            MonthGrid.isSameDay(w.day, DateTime(2026, 11, 23)) &&
            w.isSelected,
      );
      expect(today, findsOneWidget);
    });

    testWidgets('it also reselects today within the same month',
        (tester) async {
      await pumpScreen(tester);
      bloc(tester).add(CalendarDaySelected(DateTime(2026, 11, 4)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(CalendarHeader.moreKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CalendarHeader.goToTodayKey));
      await tester.pumpAndSettle();

      expect(bloc(tester).state.selectedDay, DateTime(2026, 11, 23));
    });
  });

  group('delete logs in a range', () {
    LogEntry logOn(int day, int id) => LogEntry(
          id: id,
          date: DateTime(2026, 11, day, 7),
          bonusTime: Duration.zero,
          userEdited: false,
          clockedInTime: DateTime(2026, 11, day, 7),
          clockedOutTime: DateTime(2026, 11, day, 15),
          onlineWork: false,
        );

    // Logs on the 3rd and 5th only: the 4th is a day without a log.
    // A small stand-in store, so reloading after a delete or undo is real.
    late List<LogEntry> stored;

    setUp(() {
      stored = [logOn(3, 31), logOn(5, 35), logOn(20, 40)];
      when(() => getLogs()).thenAnswer((_) async => List.of(stored));
      when(() => repository.deleteLogs(any())).thenAnswer((inv) async {
        final ids = inv.positionalArguments.single as List<int>;
        stored.removeWhere((l) => ids.contains(l.id));
      });
      when(() => repository.addLog(any())).thenAnswer((inv) async {
        stored.add(inv.positionalArguments.single as LogEntry);
      });
    });

    Future<void> openRangePicker(WidgetTester tester) async {
      await tester.tap(find.byKey(CalendarHeader.moreKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CalendarHeader.deleteLogsKey));
      await tester.pumpAndSettle();
    }

    // The range picker lists several months, so a day is found by its full
    // date, not by its number.
    Future<void> pickRange(WidgetTester tester, int from, int to) async {
      final dialog = find.byType(DateRangePickerDialog);
      for (final day in [from, to]) {
        await tester.tap(find.descendant(
          of: dialog,
          matching: find.bySemanticsLabel(RegExp('November $day, 2026')),
        ));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.descendant(of: dialog, matching: find.text('Save')));
      await tester.pumpAndSettle();
    }

    testWidgets('confirming deletes the logs in the range and skips empty days',
        (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);

      expect(find.byType(ConfirmDeleteLogsDialog), findsOneWidget);
      await tester.tap(find.byKey(ConfirmDeleteLogsDialog.confirmKey));
      await tester.pumpAndSettle();

      verify(() => repository.deleteLogs([31, 35])).called(1);
      expect(find.byType(ConfirmDeleteLogsDialog), findsNothing);
    });

    testWidgets('undo puts the deleted logs back with their ids',
        (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);
      await tester.tap(find.byKey(ConfirmDeleteLogsDialog.confirmKey));
      await tester.pumpAndSettle();
      expect(stored.map((l) => l.id), [40]);

      await tester.tap(find.byType(SnackBarAction));
      await tester.pumpAndSettle();

      final restored = verify(() => repository.addLog(captureAny()))
          .captured
          .cast<LogEntry>();
      expect(restored.map((l) => l.id), [31, 35]);
      expect(stored.map((l) => l.id), unorderedEquals([31, 35, 40]));
    });

    testWidgets('a day logged after the delete keeps its new log on undo',
        (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);
      await tester.tap(find.byKey(ConfirmDeleteLogsDialog.confirmKey));
      await tester.pumpAndSettle();

      // The user logs the 3rd again before pressing Undo.
      tester
          .element(find.byType(CalendarScreen))
          .read<CalendarBloc>()
          .add(CalendarLogsAdded([logOn(3, 99)]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SnackBarAction));
      await tester.pumpAndSettle();

      expect(stored.map((l) => l.id), unorderedEquals([99, 35, 40]));
    });

    testWidgets('cancelling shows no undo', (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);
      await tester.tap(find.byKey(ConfirmDeleteLogsDialog.cancelKey));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBarAction), findsNothing);
    });

    testWidgets('the confirmation counts only days that have a log',
        (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);

      final dialog = tester.widget<ConfirmDeleteLogsDialog>(
          find.byType(ConfirmDeleteLogsDialog));
      expect(dialog.count, 2);
    });

    testWidgets('cancelling deletes nothing', (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 3, 5);

      await tester.tap(find.byKey(ConfirmDeleteLogsDialog.cancelKey));
      await tester.pumpAndSettle();

      verifyNever(() => repository.deleteLogs(any()));
      expect(find.byType(ConfirmDeleteLogsDialog), findsNothing);
    });

    testWidgets('a range with no logs does not ask to confirm',
        (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);
      await pickRange(tester, 7, 9);

      expect(find.byType(ConfirmDeleteLogsDialog), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      verifyNever(() => repository.deleteLogs(any()));
    });

    testWidgets('closing the range picker does nothing', (tester) async {
      await pumpScreen(tester);
      await openRangePicker(tester);

      await tester.tap(find.descendant(
        of: find.byType(DateRangePickerDialog),
        matching: find.byType(CloseButton),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDeleteLogsDialog), findsNothing);
      verifyNever(() => repository.deleteLogs(any()));
    });
  });

  group('month and year picker', () {
    CalendarBloc bloc(WidgetTester tester) =>
        tester.element(find.byType(CalendarScreen)).read<CalendarBloc>();

    Finder dayCell(DateTime day) => find.byWidgetPredicate(
          (w) => w is DayCell && MonthGrid.isSameDay(w.day, day),
        );

    Future<void> openPicker(WidgetTester tester) async {
      await tester.tap(find.byKey(CalendarHeader.titleKey));
      await tester.pumpAndSettle();
    }

    Future<void> pickMonth(WidgetTester tester, int month) async {
      await tester.tap(find.byKey(MonthYearPickerDialog.monthKey(month)));
      await tester.pumpAndSettle();
    }

    testWidgets('the grid follows the bloc when the month changes elsewhere',
        (tester) async {
      await pumpScreen(tester);

      bloc(tester).add(CalendarMonthChanged(DateTime(2027, 3)));
      await tester.pumpAndSettle();

      expect(bloc(tester).state.visibleMonth, DateTime(2027, 3));
      expect(dayCell(DateTime(2027, 3, 15)), findsOneWidget);
    });

    testWidgets('picking a month jumps the calendar there', (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);

      await pickMonth(tester, 3);

      expect(find.byType(MonthYearPickerDialog), findsNothing);
      expect(bloc(tester).state.visibleMonth, DateTime(2026, 3));
      expect(dayCell(DateTime(2026, 3, 15)), findsOneWidget);
    });

    testWidgets('the year arrows change the year before picking',
        (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);

      await tester.tap(find.byKey(MonthYearPickerDialog.nextYearKey));
      await tester.pumpAndSettle();
      await pickMonth(tester, 5);

      expect(bloc(tester).state.visibleMonth, DateTime(2027, 5));
      expect(dayCell(DateTime(2027, 5, 15)), findsOneWidget);
    });

    testWidgets('the year list picks a far-away year', (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);

      await tester.tap(find.byKey(MonthYearPickerDialog.yearKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2020'));
      await tester.pumpAndSettle();

      expect(find.byType(YearPicker), findsNothing);
      await pickMonth(tester, 1);
      expect(bloc(tester).state.visibleMonth, DateTime(2020, 1));
    });

    testWidgets('dismissing the picker leaves the month alone', (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(MonthYearPickerDialog), findsNothing);
      expect(bloc(tester).state.visibleMonth, DateTime(2026, 11));
    });

    testWidgets('swiping still works after a jump', (tester) async {
      await pumpScreen(tester);
      await openPicker(tester);
      await pickMonth(tester, 3);

      await tester.drag(find.byType(MonthPager), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(bloc(tester).state.visibleMonth, DateTime(2026, 4));
    });
  });
}
