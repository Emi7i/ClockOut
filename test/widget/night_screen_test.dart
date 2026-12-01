import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/tracks/bonus_track.dart';
import 'package:clock_app/domain/tracks/remote_track.dart';
import 'package:clock_app/domain/tracks/vacation_track.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/screens/home_screen.dart';
import 'package:clock_app/features/clock/widgets/scene/night_readout.dart';
import 'package:clock_app/features/clock/widgets/scene/night_track_values.dart';
import 'package:clock_app/features/clock/widgets/scene/night_tracks.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/memory_bank_repository.dart';
import '../helpers/memory_settings_repository.dart';

class _MockClockBloc extends MockBloc<ClockEvent, ClockState>
    implements ClockBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

Future<void> _loadFonts(WidgetTester tester) async {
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
}

NightTrackValues stats({
  Duration bank = const Duration(hours: 11),
  int used = 8,
  bool remoteAvailable = true,
}) =>
    NightTrackValues(
      vacation: vacationStatus(takenDays: used),
      remote: RemoteStatus(daysAvailable: 1, daysLeft: remoteAvailable ? 1 : 0),
      bonus: bonusStatus(bank),
    );

Finder body(NightBody b) => find.byKey(ValueKey('night-body-${b.name}'));

void main() {
  group('Night bodies and readout', () {
    late ValueNotifier<NightBody> selected;

    Future<void> pumpNight(
      WidgetTester tester,
      NightTrackValues values, {
      double scene = 1,
    }) async {
      await _loadFonts(tester);
      tester.view.physicalSize = const Size(388 * 2, 764 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      selected = ValueNotifier<NightBody>(NightBody.bonus);
      addTearDown(selected.dispose);
      final sceneAnim = AlwaysStoppedAnimation<double>(scene);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Stack(children: [
            Positioned.fill(
              child: NightTracks(
                scene: sceneAnim,
                values: values,
                selected: selected,
                onSelect: (b) => selected.value = b,
              ),
            ),
            Positioned.fill(
              child: NightReadout(
                scene: sceneAnim,
                values: values,
                selected: selected,
              ),
            ),
          ]),
        ),
      ));
      await tester.pump();
    }

    testWidgets('each body has a short label under it', (t) async {
      await pumpNight(t, stats());
      expect(find.text('Vacation'), findsOneWidget);
      expect(find.text('Remote'), findsOneWidget);
      expect(find.text('Bonus'), findsOneWidget);
    });

    testWidgets('Bonus is selected by default and shown in the readout',
        (t) async {
      await pumpNight(t, stats(bank: const Duration(hours: 11)));
      expect(selected.value, NightBody.bonus);
      expect(find.text('Bonus earned:'), findsOneWidget);
      expect(find.text('11 hours'), findsOneWidget);
      // Only the selected body speaks.
      expect(find.text('Vacation days:'), findsNothing);
      expect(find.text('Remote:'), findsNothing);
    });

    testWidgets('tapping a body selects it and shows its text', (t) async {
      await pumpNight(t, stats(used: 8));

      await t.tap(body(NightBody.vacation));
      await t.pumpAndSettle();
      expect(selected.value, NightBody.vacation);
      expect(find.text('Vacation days:'), findsOneWidget);
      expect(find.text('14/22'), findsOneWidget);
      expect(find.text('Bonus earned:'), findsNothing);

      await t.tap(body(NightBody.remote));
      await t.pumpAndSettle();
      expect(selected.value, NightBody.remote);
      expect(find.text('Remote:'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      expect(find.text('left this week'), findsOneWidget);
      expect(find.text('Vacation days:'), findsNothing);

      await t.tap(body(NightBody.bonus));
      await t.pumpAndSettle();
      expect(selected.value, NightBody.bonus);
      expect(find.text('Bonus earned:'), findsOneWidget);
    });

    testWidgets('a used remote day reads 0/1 left this week', (t) async {
      await pumpNight(t, stats(remoteAvailable: false));
      await t.tap(body(NightBody.remote));
      await t.pumpAndSettle();
      expect(find.text('0/1'), findsOneWidget);
      expect(find.text('left this week'), findsOneWidget);
    });

    group('the text looks like the Figma frame', () {
      /// The block's vertical middle: top of its first line to bottom of its
      /// last. Figma centres each body's text on a fixed point.
      double middle(WidgetTester t, String first, String last) =>
          (t.getTopLeft(find.text(first)).dy +
              t.getBottomLeft(find.text(last)).dy) /
          2;

      TextStyle styleOf(WidgetTester t, String text) =>
          t.widget<Text>(find.text(text)).style!;

      testWidgets('Bonus: centred at (200, 668.5), figure in green, 32 px like its title',
          (t) async {
        await pumpNight(t, stats(bank: const Duration(hours: 2, minutes: 3)));
        expect(find.text('2 hours 3 minutes'), findsOneWidget);
        expect(t.getCenter(find.text('Bonus earned:')).dx, closeTo(200, 0.5));
        expect(middle(t, 'Bonus earned:', '2 hours 3 minutes'),
            closeTo(668.5, 1.5));

        final title = styleOf(t, 'Bonus earned:');
        expect(title.fontFamily, 'Iceland');
        expect(title.fontSize, 32);
        expect(title.color, Colors.white);
        final figure = styleOf(t, '2 hours 3 minutes');
        expect(figure.fontSize, 32); // the same size as "Bonus earned:"
        expect(figure.color, AppColors.bonusGreen);
      });

      testWidgets('Bonus: even a long figure stays on one line at 32 px',
          (t) async {
        await pumpNight(t, stats(bank: const Duration(hours: 10, minutes: 30)));
        final figure = find.text('10 hours 30 minutes');
        expect(figure, findsOneWidget);
        expect(styleOf(t, '10 hours 30 minutes').fontSize, 32);
        expect(t.getSize(figure).height, lessThan(32 * 1.1761 * 1.5)); // 1 line
        expect(t.getSize(figure).width, lessThan(340));
      });

      testWidgets('Vacation: centred at (199.5, 679), figure in pink',
          (t) async {
        await pumpNight(t, stats(used: 8));
        await t.tap(body(NightBody.vacation));
        await t.pumpAndSettle();
        expect(t.getCenter(find.text('Vacation days:')).dx, closeTo(199.5, 0.5));
        expect(middle(t, 'Vacation days:', '14/22'), closeTo(679, 1.5));
        expect(styleOf(t, '14/22').fontSize, 32);
        expect(styleOf(t, '14/22').color, AppColors.vacationPink);
        expect(styleOf(t, 'Vacation days:').color, Colors.white);
      });

      testWidgets('Remote: centred at (199.5, 673), figure in purple',
          (t) async {
        await pumpNight(t, stats());
        await t.tap(body(NightBody.remote));
        await t.pumpAndSettle();
        expect(t.getCenter(find.text('Remote:')).dx, closeTo(199.5, 0.5));
        expect(middle(t, 'Remote:', 'left this week'), closeTo(673, 1.5));
        expect(styleOf(t, '1/1').color, AppColors.remotePurple);
        expect(styleOf(t, 'left this week').color, Colors.white);
      });
    });

    testWidgets('every body has a tap target of at least 48 px', (t) async {
      await pumpNight(t, stats());
      for (final b in NightBody.values) {
        final size = t.getSize(body(b));
        expect(size.width, greaterThanOrEqualTo(48), reason: b.name);
        expect(size.height, greaterThanOrEqualTo(48), reason: b.name);
      }
    });

    testWidgets('only the selected body has its ring showing', (t) async {
      await pumpNight(t, stats());
      double ringOpacity() => t
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .where((w) => w.child is DecoratedBox)
          .map((w) => w.opacity)
          .fold(0.0, (a, b) => a + b);
      expect(ringOpacity(), 1);
      await t.tap(body(NightBody.vacation));
      await t.pumpAndSettle();
      expect(ringOpacity(), 1); // still exactly one ring
    });

    testWidgets('there is no Convert button: vacation days are fixed',
        (t) async {
      await pumpNight(t, stats(bank: const Duration(hours: 11)));
      expect(find.text('Convert'), findsNothing);
      await t.tap(body(NightBody.vacation));
      await t.pumpAndSettle();
      expect(find.text('Convert'), findsNothing);
    });

    testWidgets('nothing reacts before the Night scene is shown', (t) async {
      await pumpNight(t, stats(), scene: 0);
      expect(find.text('Vacation'), findsNothing);
      expect(find.text('Bonus earned:'), findsNothing);
    });

    testWidgets('while fading in, taps are ignored', (t) async {
      await pumpNight(t, stats(), scene: 0.65);
      await t.tap(body(NightBody.vacation), warnIfMissed: false);
      expect(selected.value, NightBody.bonus);
    });

    testWidgets('an overdrawn bank shows a minus sign', (t) async {
      await pumpNight(t, stats(bank: const Duration(minutes: -90)));
      expect(find.text('Bonus earned:'), findsOneWidget);
      expect(find.text('−1 hour 30 minutes'), findsOneWidget);
    });

    testWidgets('the readout takes no touches', (t) async {
      await pumpNight(t, stats());
      expect(
        find.descendant(
            of: find.byType(NightReadout), matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
    });
  });

  group('Night on the home screen (real bank, in-memory logs)', () {
    late _MockClockBloc clockBloc;
    late _MockSettingsBloc settingsBloc;
    late _MemoryLogRepository memory;
    late NightStatsCubit stats;

    setUp(() {
      // One normal day that earned 11 h of bonus: the bank is 11 h. Eight
      // vacation days taken this year, and no remote day yet this week.
      memory = _MemoryLogRepository([
        for (var d = 2; d < 10; d++)
          LogEntry.manual(
            type: LogType.vacation,
            day: DateTime(2026, 3, d),
            shiftDuration: const Duration(hours: 8),
          ),
        LogEntry(
          id: 1,
          date: DateTime(2026, 11, 20),
          bonusTime: const Duration(hours: 11),
          userEdited: false,
          onlineWork: false,
        ),
      ]);
      // "Now" is Tuesday 2026-11-24, so the logs above are this year's.
      stats = NightStatsCubit(
        getLogs: GetLogsUseCase(memory),
        getStartingBalance: zeroStartingBalance(),
        getDayAllowances: defaultDayAllowances(),
        now: () => DateTime(2026, 11, 24, 9),
      );

      clockBloc = _MockClockBloc();
      settingsBloc = _MockSettingsBloc();
      when(() => clockBloc.state)
          .thenReturn(ClockIdle(currentTime: DateTime(2026, 11, 24, 9)));
      when(() => clockBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => settingsBloc.state).thenReturn(const SettingsLoaded(
        accentColor: Color(0xFF3685DF),
        is12HourFormat: true,
        alarmDelayMinutes: 15,
      ));
    });

    /// A widget test that also stops the cubit's midnight timer before it
    /// ends (a pending timer fails a widget test; close is not awaited, since
    /// a close future never completes in fake time).
    void nightTest(String name, Future<void> Function(WidgetTester) body) =>
        testWidgets(name, (t) async {
          await body(t);
          unawaited(stats.close());
        });

    Future<void> openNight(WidgetTester tester) async {
      await _loadFonts(tester);
      tester.view.physicalSize = const Size(388 * 2, 764 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ClockBloc>.value(value: clockBloc),
            BlocProvider<SettingsBloc>.value(value: settingsBloc),
            BlocProvider<NightStatsCubit>.value(value: stats),
          ],
          child: HomeScreen(onSettingsTap: () {}, onCalendarTap: () {}),
        ),
      ));
      await tester.pump();
      // Swipe up: Day -> Night (about 1.4 s).
      final g = await tester.startGesture(const Offset(300, 400));
      await g.moveBy(const Offset(0, -30));
      await g.moveBy(const Offset(0, -100));
      await g.up();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    nightTest('the readout shows the real bank from the logs', (t) async {
      await openNight(t);
      expect(find.text('Bonus earned:'), findsOneWidget);
      expect(find.text('11 hours'), findsOneWidget);
    });

    nightTest('vacation and remote come from the logs, not made-up values',
        (t) async {
      await openNight(t);

      await t.tap(find.byKey(const ValueKey('night-body-vacation')));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('14/22'), findsOneWidget); // 8 taken

      await t.tap(find.byKey(const ValueKey('night-body-remote')));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('1/1'), findsOneWidget);

      // A remote day is logged this week (Monday): it is used up.
      memory.logs.add(LogEntry.manual(
        type: LogType.remote,
        day: DateTime(2026, 11, 23),
        shiftDuration: const Duration(hours: 8),
      ));
      await stats.refresh();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('0/1'), findsOneWidget);
    });

    nightTest('no Convert button on the home screen', (t) async {
      await openNight(t);
      expect(find.text('Convert'), findsNothing);
    });

    nightTest('the moon follows a log that changes the bank', (t) async {
      await openNight(t);
      expect(find.text('11 hours'), findsOneWidget);

      // A shift ended early: 8 h less. The bank is read again.
      memory.logs.add(LogEntry(
        id: 2,
        date: DateTime(2026, 11, 21),
        bonusTime: const Duration(hours: -8),
        userEdited: false,
        onlineWork: false,
      ));
      await stats.refresh();
      await t.pump(const Duration(milliseconds: 400));

      // "Bonus earned" is the bank (11 h − 8 h), not the 11 h ever earned.
      expect(find.text('3 hours'), findsOneWidget);
      expect(find.text('11 hours'), findsNothing);
    });
  });
}

/// The logs, in memory: just enough of a [LogRepository] for the Night stats.
class _MemoryLogRepository implements LogRepository {
  final List<LogEntry> logs;
  _MemoryLogRepository(List<LogEntry> initial) : logs = List.of(initial);

  @override
  Future<List<LogEntry>> getLogs() async => List.of(logs);

  @override
  Future<void> addLog(LogEntry entry) async => logs.add(entry);

  @override
  Future<void> deleteAllLogs() async => logs.clear();

  @override
  Future<void> deleteLog(int id) async => logs.removeWhere((l) => l.id == id);

  @override
  Future<void> deleteLogs(List<int> ids) async =>
      logs.removeWhere((l) => ids.contains(l.id));

  @override
  Future<void> updateLog(LogEntry entry) async {}
}
