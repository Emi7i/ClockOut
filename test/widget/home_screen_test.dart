import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/screens/home_screen.dart';
import 'package:clock_app/features/clock/widgets/scene/caption_pool.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_caption.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockClockBloc extends MockBloc<ClockEvent, ClockState>
    implements ClockBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockNightStats extends MockCubit<NightStatsState>
    implements NightStatsCubit {}

void main() {
  setUpAll(() => registerFallbackValue(const ClockOutRequested()));

  late _MockClockBloc clockBloc;
  late _MockSettingsBloc settingsBloc;
  late _MockNightStats nightStats;
  late StreamController<ClockState> states;
  late ClockState current;

  final startShift = find.text('Start\nShift');

  ClockState idle() => ClockIdle(currentTime: DateTime(2026, 11, 24, 9));
  ClockState active(DateTime since) => ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: since,
        remaining: const Duration(hours: 8),
      );

  void emit(ClockState s) {
    current = s;
    states.add(s);
  }

  setUp(() {
    clockBloc = _MockClockBloc();
    settingsBloc = _MockSettingsBloc();
    nightStats = _MockNightStats();
    when(() => nightStats.state).thenReturn(NightStatsState());
    when(() => nightStats.refresh()).thenAnswer((_) async {});
    states = StreamController<ClockState>.broadcast();
    addTearDown(states.close);
    current = idle();
    when(() => clockBloc.state).thenAnswer((_) => current);
    when(() => clockBloc.stream).thenAnswer((_) => states.stream);
    when(() => settingsBloc.state).thenReturn(const SettingsLoaded(
      accentColor: Color(0xFF3685DF),
      is12HourFormat: true,
      alarmDelayMinutes: 15,
    ));
  });

  Future<void> pumpHome(WidgetTester tester) async {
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

    await tester.pumpWidget(MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider<ClockBloc>.value(value: clockBloc),
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
          BlocProvider<NightStatsCubit>.value(value: nightStats),
        ],
        child: HomeScreen(onSettingsTap: () {}, onCalendarTap: () {}),
      ),
    ));
    await tester.pump();
  }

  /// The ring keeps turning forever, so pumpAndSettle would never return.
  Future<void> play(WidgetTester t, Duration total) async {
    const step = Duration(milliseconds: 50);
    for (var d = Duration.zero; d < total; d += step) {
      await t.pump(step);
    }
  }

  testWidgets('idle: the Start Shift card is shown', (t) async {
    await pumpHome(t);
    expect(startShift, findsOneWidget);
  });

  testWidgets('tapping Start Shift clocks in and plays the 3 s intro once',
      (t) async {
    await pumpHome(t);
    await t.tap(startShift);
    await t.pump();
    verify(() => clockBloc.add(any(that: isA<ClockInRequested>())))
        .called(1);

    emit(active(DateTime.now()));
    await play(t, const Duration(seconds: 1));
    expect(startShift, findsNothing); // the card collapses almost at once
    await play(t, const Duration(seconds: 3));
    expect(startShift, findsNothing); // and stays away while the shift runs
  });

  testWidgets('reopening with a shift running skips the intro', (t) async {
    current = active(DateTime.now().subtract(const Duration(hours: 3)));
    await pumpHome(t);
    expect(startShift, findsNothing);
    // No debug controls leak into release, but they exist in tests (debug).
    expect(find.text('Clock out (debug)'), findsOneWidget);
  });

  testWidgets('clock-out: the UFO laps out of sight, then the card returns',
      (t) async {
    current = active(DateTime.now().subtract(const Duration(hours: 8)));
    await pumpHome(t);
    expect(startShift, findsNothing);

    emit(idle());
    await t.pump();
    // During the lap (1.3 s from the right end) the card is still away.
    await play(t, const Duration(milliseconds: 1000));
    expect(startShift, findsNothing);
    // Lap (1.3 s) + intro in reverse (3 s) + margin.
    await play(t, const Duration(milliseconds: 3500));
    expect(startShift, findsOneWidget);
  });

  testWidgets('clock-out during the intro just runs the intro back',
      (t) async {
    await pumpHome(t);
    await t.tap(startShift);
    emit(active(DateTime.now()));
    await play(t, const Duration(milliseconds: 1200));
    emit(idle());
    await play(t, const Duration(seconds: 4));
    expect(startShift, findsOneWidget);
  });

  testWidgets('the card cannot be tapped again while the sequence runs',
      (t) async {
    current = active(DateTime.now().subtract(const Duration(hours: 8)));
    await pumpHome(t);
    emit(idle());
    await play(t, const Duration(seconds: 1));
    // No card on screen to tap during the lap.
    expect(startShift, findsNothing);
    verifyNever(() => clockBloc.add(any(that: isA<ClockInRequested>())));
  });

  group('the caption above the ring', () {
    final caption = find.byType(ShiftCaption);

    String shown(WidgetTester t) =>
        t.widget<ShiftCaption>(caption).text.value;

    testWidgets('idle: no caption', (t) async {
      await pumpHome(t);
      await play(t, const Duration(milliseconds: 500));
      expect(caption, findsNothing);
    });

    testWidgets('it appears only once the UFO has landed', (t) async {
      await pumpHome(t);
      emit(active(DateTime.now()));
      // The intro is still flying (it lands at ~2.6 s of its 3 s).
      await play(t, const Duration(milliseconds: 2000));
      expect(caption, findsNothing);
      await play(t, const Duration(milliseconds: 1500));
      expect(caption, findsOneWidget);
    });

    testWidgets('reopening mid-shift shows the same caption straight away',
        (t) async {
      final since = DateTime.now().subtract(const Duration(hours: 3, minutes: 5));
      current = active(since);
      await pumpHome(t);
      expect(caption, findsOneWidget);
      expect(shown(t), CaptionPool.captionFor(since, 3));
    });

    testWidgets('every bloc tick re-reads the hour: a new hour, a new caption',
        (t) async {
      final since = DateTime.now().subtract(const Duration(minutes: 30));
      current = active(since);
      await pumpHome(t);
      expect(shown(t), CaptionPool.captionFor(since, 0));

      // The clock-in time is edited to 1 h 5 min ago (or an hour simply
      // passes): the next tick lands in hour 1.
      final earlier = DateTime.now().subtract(const Duration(hours: 1, minutes: 5));
      emit(active(earlier));
      await play(t, const Duration(milliseconds: 100));
      expect(shown(t), CaptionPool.captionFor(earlier, 1));
    });

    testWidgets('clock-out clears it', (t) async {
      current = active(DateTime.now().subtract(const Duration(hours: 8)));
      await pumpHome(t);
      expect(shown(t), isNotEmpty);

      emit(idle());
      await play(t, const Duration(milliseconds: 500));
      expect(shown(t), isEmpty);
    });
  });

  group('one entry per day', () {
    final existing = LogEntry(
      id: 1,
      date: DateTime(2026, 11, 24),
      bonusTime: Duration.zero,
      userEdited: true,
      onlineWork: true,
    );

    ClockIdle conflict() => ClockIdle(
          currentTime: DateTime(2026, 11, 24, 9),
          conflictingLog: existing,
        );

    testWidgets('a day that already has an entry asks before starting',
        (t) async {
      await pumpHome(t);
      await t.tap(startShift);
      await t.pump();
      // The bloc found today's entry and did not start the shift.
      emit(conflict());
      await t.pump(const Duration(milliseconds: 400));

      expect(find.text("Replace today's entry?"), findsOneWidget);
      expect(find.textContaining('Remote work'), findsOneWidget);
      // The card is still there and no intro has started.
      expect(startShift, findsOneWidget);
    });

    testWidgets('Cancel: the question is dropped and nothing starts',
        (t) async {
      await pumpHome(t);
      await t.tap(startShift);
      emit(conflict());
      await t.pump(const Duration(milliseconds: 400));

      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 400));

      verify(() => clockBloc.add(any(that: isA<ClockInConflictDismissed>())))
          .called(1);
      verifyNever(() => clockBloc.add(any(
          that: isA<ClockInRequested>()
              .having((e) => e.confirmedReplace, 'confirmedReplace', true))));
      expect(startShift, findsOneWidget);
    });

    testWidgets('Replace: starts the shift, confirmed, and plays the intro',
        (t) async {
      await pumpHome(t);
      await t.tap(startShift);
      emit(conflict());
      await t.pump(const Duration(milliseconds: 400));

      await t.tap(find.text('Replace'));
      await t.pump(const Duration(milliseconds: 400));
      verify(() => clockBloc.add(any(
          that: isA<ClockInRequested>()
              .having((e) => e.confirmedReplace, 'confirmedReplace', true)))).called(1);

      // The bloc then reports the running shift and the intro plays.
      emit(active(DateTime.now()));
      await play(t, const Duration(seconds: 1));
      expect(startShift, findsNothing);
    });

    testWidgets('tapping the card does not start the intro by itself',
        (t) async {
      await pumpHome(t);
      await t.tap(startShift);
      await play(t, const Duration(seconds: 1));
      // Until the bloc reports a running shift, nothing moves.
      expect(startShift, findsOneWidget);
    });

    testWidgets('a double tap sends only one request', (t) async {
      await pumpHome(t);
      await t.tap(startShift);
      await t.tap(startShift, warnIfMissed: false);
      verify(() => clockBloc.add(any(that: isA<ClockInRequested>())))
          .called(1);
    });
  });

  group('grace period toast', () {
    testWidgets('a shift that was too short says it was not saved',
        (t) async {
      current = active(DateTime.now());
      await pumpHome(t);

      current = ClockIdle(
        currentTime: DateTime(2026, 11, 24, 9, 5),
        sessionTooShort: true,
      );
      states.add(current);
      await t.pump(const Duration(milliseconds: 300));

      expect(find.text('Session too short – not saved'), findsOneWidget);
    });

    testWidgets('a saved shift shows no toast', (t) async {
      current = active(DateTime.now().subtract(const Duration(hours: 8)));
      await pumpHome(t);

      emit(idle());
      await t.pump(const Duration(milliseconds: 300));

      expect(find.text('Session too short – not saved'), findsNothing);
    });
  });

  group('the real bank is refreshed', () {
    testWidgets('when the screen opens', (t) async {
      await pumpHome(t);
      verify(() => nightStats.refresh()).called(greaterThanOrEqualTo(1));
    });

    testWidgets('when a shift ends (it wrote a log)', (t) async {
      current = active(DateTime.now().subtract(const Duration(hours: 8)));
      await pumpHome(t);
      clearInteractions(nightStats);

      emit(idle());
      await t.pump(const Duration(milliseconds: 100));

      verify(() => nightStats.refresh()).called(1);
    });

    testWidgets('when the scene starts moving to Night', (t) async {
      await pumpHome(t);
      clearInteractions(nightStats);

      final g = await t.startGesture(const Offset(300, 400));
      await g.moveBy(const Offset(0, -30));
      await g.moveBy(const Offset(0, -100));
      await g.up();
      await t.pump(const Duration(milliseconds: 100));

      verify(() => nightStats.refresh()).called(1);
    });

    testWidgets('when the app comes back to the foreground (the date may have '
        'changed while it slept)', (t) async {
      await pumpHome(t);
      clearInteractions(nightStats);

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      verifyNever(() => nightStats.refresh());

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      verify(() => nightStats.refresh()).called(1);
    });
  });
}
