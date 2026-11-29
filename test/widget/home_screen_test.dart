import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/screens/home_screen.dart';
import 'package:clock_app/features/clock/widgets/scene/caption_pool.dart';
import 'package:clock_app/features/clock/widgets/scene/curved_text.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_caption.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_panel.dart';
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
    // No debug controls leak into release, but the speed toggle exists in
    // tests (debug). The debug clock-out is gone: End shift is real now.
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('Clock out (debug)'), findsNothing);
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

    testWidgets('the caption is 2 bigger than Figma draws it (18, not 16)',
        (t) async {
      current = active(DateTime.now().subtract(const Duration(hours: 1)));
      await pumpHome(t);
      final paint = t.widget<CustomPaint>(find
          .descendant(of: caption, matching: find.byType(CustomPaint))
          .first);
      final glyph = (paint.painter as CurvedTextPainter).layout.glyphs.first;
      expect((glyph.painter.text as TextSpan).style!.fontSize, 18);
    });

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

  group('the running-shift screen', () {
    /// A shift that has run for [elapsed], as the bloc would report it.
    ClockActive shiftAt(
      Duration elapsed, {
      bool ringing = false,
      Duration? nextAlarmIn,
    }) {
      final left = const Duration(hours: 8) - elapsed;
      return ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(elapsed),
        remaining: left.isNegative ? Duration.zero : left,
        isRinging: ringing,
        nextAlarmIn: nextAlarmIn,
      );
    }

    const over = Duration(hours: 8, minutes: 10);
    final changeStart = find.text('Change start time');
    final endEarly = find.text('End shift early');
    final endShift = find.text('End shift');
    final stopAlarm = find.text('Stop alarm');
    final nextAlarm = find.text('Next alarm in');

    Future<void> swipeUp(WidgetTester t) async {
      final g = await t.startGesture(const Offset(300, 400));
      await g.moveBy(const Offset(0, -30));
      await g.moveBy(const Offset(0, -100));
      await g.up();
      await play(t, const Duration(milliseconds: 1600));
    }

    testWidgets('idle: none of it is there', (t) async {
      await pumpHome(t);
      expect(changeStart, findsNothing);
      expect(endEarly, findsNothing);
      expect(endShift, findsNothing);
      expect(stopAlarm, findsNothing);
      expect(find.text('remaining'), findsNothing);
    });

    testWidgets('running: start time, time remaining and both buttons',
        (t) async {
      current = shiftAt(const Duration(hours: 6, minutes: 29));
      await pumpHome(t);

      expect(changeStart, findsOneWidget);
      expect(endEarly, findsOneWidget);
      expect(find.textContaining('Shift started at '), findsOneWidget);
      expect(find.text('1 hour 31 min'), findsOneWidget);
      expect(find.text('remaining'), findsOneWidget);
      // Not the over / ringing screens.
      expect(endShift, findsNothing);
      expect(stopAlarm, findsNothing);
      expect(nextAlarm, findsNothing);
    });

    testWidgets('it follows the bloc: the countdown moves on', (t) async {
      current = shiftAt(const Duration(hours: 6, minutes: 29));
      await pumpHome(t);
      expect(find.text('1 hour 31 min'), findsOneWidget);

      emit(shiftAt(const Duration(hours: 7, minutes: 15)));
      await play(t, const Duration(milliseconds: 100));
      expect(find.text('45 min'), findsOneWidget);
    });

    testWidgets('it appears only after the UFO has landed', (t) async {
      await pumpHome(t);
      emit(shiftAt(const Duration(minutes: 1)));
      await play(t, const Duration(milliseconds: 2000)); // still flying
      expect(changeStart, findsNothing);
      await play(t, const Duration(milliseconds: 1500));
      expect(changeStart, findsOneWidget);
      expect(endEarly, findsOneWidget);
    });

    testWidgets('the buttons are at least 48 px tall to tap', (t) async {
      current = shiftAt(const Duration(hours: 2));
      await pumpHome(t);
      for (final label in [changeStart, endEarly]) {
        final target = find
            .ancestor(of: label, matching: find.byType(GestureDetector))
            .first;
        expect(t.getSize(target).height, greaterThanOrEqualTo(48));
      }
    });

    group('anchored to the bottom', () {
      // The design frame is 388 × 764; a phone of the same width but another
      // height gets (height − 764) px more (or less) room above the Earth.
      Future<void> resize(WidgetTester t, double height) async {
        t.view.physicalSize = Size(388 * 2, height * 2);
        await t.pump();
      }

      Finder art(Finder label) => find
          .descendant(
              of: find
                  .ancestor(of: label, matching: find.byType(GestureDetector))
                  .first,
              matching: find.byType(Image))
          .first;

      testWidgets('the running screen moves with the bottom edge, as one',
          (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);

        List<double> ys() => [
              t.getTopLeft(art(changeStart)).dy,
              t.getCenter(find.textContaining('Shift started at ')).dy,
              t.getCenter(find.text('1 hour 31 min')).dy,
              t.getCenter(find.text('remaining')).dy,
              t.getTopLeft(art(endEarly)).dy,
            ];
        final normal = ys();

        await resize(t, 900); // 136 px taller: the extra room is above
        expect(ys(), [for (final y in normal) closeTo(y + 136, 0.5)]);

        await resize(t, 700); // 64 px shorter: it moves up with the Earth
        expect(ys(), [for (final y in normal) closeTo(y - 64, 0.5)]);
      });

      testWidgets('the End shift screen moves with the bottom edge, as one',
          (t) async {
        current = shiftAt(over,
            nextAlarmIn: const Duration(minutes: 30, seconds: 15));
        await pumpHome(t);

        List<double> ys() => [
              t.getTopLeft(art(changeStart)).dy,
              t.getTopLeft(art(endShift)).dy,
              t.getCenter(nextAlarm).dy,
              t.getCenter(find.text('30 min 15sec')).dy,
            ];
        final normal = ys();

        await resize(t, 900);
        expect(ys(), [for (final y in normal) closeTo(y + 136, 0.5)]);

        await resize(t, 700);
        expect(ys(), [for (final y in normal) closeTo(y - 64, 0.5)]);
      });

      testWidgets('so does the Stop alarm sign', (t) async {
        current = shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);

        final normal = t.getTopLeft(art(stopAlarm)).dy;
        await resize(t, 900);
        expect(t.getTopLeft(art(stopAlarm)).dy, closeTo(normal + 136, 0.5));
      });

      // ── ...but never above the top bar ────────────────────────────────

      /// A status bar of [logical] px (the test view counts physical pixels).
      void statusBar(WidgetTester t, double logical) {
        final padding = FakeViewPadding(top: logical * 2);
        t.view.padding = padding;
        t.view.viewPadding = padding;
      }

      /// Where the screens must stay below: a 48 px status bar, the top bar and
      /// the clear gap.
      final floor = 48 + AppDimensions.topBarHeight + ShiftPanel.topBarGap;

      testWidgets('AppDimensions.topBarHeight is the real height of the top '
          'bar', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        expect(t.getSize(find.byType(LiveClockTopBar)).height,
            closeTo(AppDimensions.topBarHeight, 2));
      });

      testWidgets('a short phone: the running screen stops under the top bar, '
          'and moves as one', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        statusBar(t, 48);
        await t.pump();

        List<double> ys() => [
              t.getTopLeft(art(changeStart)).dy,
              t.getCenter(find.textContaining('Shift started at ')).dy,
              t.getCenter(find.text('1 hour 31 min')).dy,
              t.getCenter(find.text('remaining')).dy,
              t.getTopLeft(art(endEarly)).dy,
            ];
        final normal = ys(); // a normal phone: there is room
        expect(normal.first, greaterThan(floor));

        await resize(t, 560); // so short that it would rise off the screen
        final short = ys();
        // Its top is exactly at the floor, below the real top bar...
        expect(short.first, closeTo(floor, 0.5));
        expect(short.first,
            greaterThanOrEqualTo(t.getBottomLeft(find.byType(LiveClockTopBar)).dy));
        // ...and every item moved by the same amount: nothing got closer.
        for (var i = 0; i < short.length; i++) {
          expect(short[i] - short.first, closeTo(normal[i] - normal.first, 0.5));
        }
      });

      testWidgets('a phone with room is not affected by the floor', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        final noBar = t.getTopLeft(art(changeStart)).dy;

        statusBar(t, 48);
        await t.pump();
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(noBar, 0.5));

        await resize(t, 900); // taller: still just anchored to the bottom
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(noBar + 136, 0.5));
      });

      testWidgets('a short phone: the End shift screen stops under the top '
          'bar too, and the sign does not jump when an alarm starts',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);
        statusBar(t, 48);
        await t.pump();
        final normal = [
          t.getTopLeft(art(changeStart)).dy,
          t.getTopLeft(art(endShift)).dy,
          t.getCenter(find.text('10 min 0sec')).dy,
        ];

        await resize(t, 560);
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(floor, 0.5));
        final short = [
          t.getTopLeft(art(changeStart)).dy,
          t.getTopLeft(art(endShift)).dy,
          t.getCenter(find.text('10 min 0sec')).dy,
        ];
        for (var i = 0; i < short.length; i++) {
          expect(short[i] - short.first, closeTo(normal[i] - normal.first, 0.5));
        }

        // The alarm starts: the button fades out but the sign stays put.
        emit(shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10)));
        await play(t, const Duration(milliseconds: 500));
        expect(changeStart, findsNothing);
        expect(t.getTopLeft(art(stopAlarm)).dy, closeTo(short[1], 0.5));
      });
    });

    group('size', () {
      TextStyle styleOf(WidgetTester t, Finder f) =>
          t.widget<Text>(f).style!;

      // How much bigger than Figma the running screen is.
      const k = 1.4;

      testWidgets('the running screen is 1.4 times the Figma size',
          (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);

        // Figma: timer 40, small lines 16, button labels 12.
        double size(Finder f) => styleOf(t, f).fontSize!;
        expect(size(find.text('1 hour 31 min')), closeTo(40 * k, 0.01));
        expect(size(find.text('remaining')), closeTo(16 * k, 0.01));
        expect(size(find.textContaining('Shift started at ')),
            closeTo(16 * k, 0.01));
        expect(size(changeStart), closeTo(12 * k, 0.01));
        expect(size(endEarly), closeTo(12 * k, 0.01));

        // The button art (Figma 173×31 and 108×31) is that much bigger too.
        Size art(Finder label) => t.getSize(find
            .descendant(
                of: find
                    .ancestor(of: label, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first);
        expect(art(changeStart).width, closeTo(173 * k, 0.5));
        expect(art(changeStart).height, closeTo(30.968 * k, 0.5));
        expect(art(endEarly).width, closeTo(108 * k, 0.5));
      });

      testWidgets('it sits lower than Figma\'s block, clear of the top bar and '
          'the ring', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        Finder pillOf(Finder label) => find
            .descendant(
                of: find
                    .ancestor(of: label, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first;

        // Figma's block starts at y 193; this one starts about there (it used
        // to grow up to y 147) and ends well above the caption (y ≈ 540).
        expect(t.getTopLeft(pillOf(changeStart)).dy, closeTo(190, 3));
        expect(t.getBottomLeft(pillOf(endEarly)).dy, lessThan(480));
        // Top to bottom in order, nothing overlapping.
        final order = [
          t.getBottomLeft(pillOf(changeStart)).dy,
          t.getTopLeft(find.textContaining('Shift started at ')).dy,
          t.getBottomLeft(find.textContaining('Shift started at ')).dy,
          t.getTopLeft(find.text('1 hour 31 min')).dy,
          t.getBottomLeft(find.text('remaining')).dy,
          t.getTopLeft(pillOf(endEarly)).dy,
        ];
        expect(order, orderedEquals([...order]..sort()));
      });

      testWidgets('the biggest countdown still fits the screen', (t) async {
        // 7 hours 59 min: the longest thing it will say.
        current = shiftAt(const Duration(minutes: 1));
        await pumpHome(t);
        final timer = find.text('7 hours 59 min');
        expect(timer, findsOneWidget);
        expect(t.getTopLeft(timer).dx, greaterThanOrEqualTo(0));
        expect(t.getTopRight(timer).dx, lessThanOrEqualTo(388));
      });

      testWidgets('the buttons use the exported art', (t) async {
        current = shiftAt(const Duration(hours: 2));
        await pumpHome(t);
        final assets = t
            .widgetList<Image>(find.byType(Image))
            .map((i) => i.image)
            .whereType<AssetImage>()
            .map((a) => a.assetName)
            .toList();
        expect(assets, contains('assets/buttons/change_start_time.png'));
        expect(assets, contains('assets/buttons/end_shift_early.png'));
      });

      testWidgets('the End shift sign is NOT made bigger', (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 30, seconds: 15));
        await pumpHome(t);
        // Figma: sign label 48, "Next alarm in" 16, countdown 40.
        expect(styleOf(t, endShift).fontSize, 48);
        expect(styleOf(t, nextAlarm).fontSize, 16);
        expect(styleOf(t, find.text('30 min 15sec')).fontSize, 40);
      });
    });

    group('End shift early', () {
      testWidgets('asks first; Cancel ends nothing', (t) async {
        current = shiftAt(const Duration(hours: 2));
        await pumpHome(t);

        await t.tap(endEarly);
        await t.pump(const Duration(milliseconds: 400));
        expect(find.text('End shift early?'), findsOneWidget);
        expect(find.textContaining('taken from your bonus balance'),
            findsOneWidget);

        await t.tap(find.text('Cancel'));
        await t.pump(const Duration(milliseconds: 400));
        expect(find.text('End shift early?'), findsNothing);
        verifyNever(() => clockBloc.add(any(that: isA<ClockOutRequested>())));
      });

      testWidgets('confirming clocks out once', (t) async {
        current = shiftAt(const Duration(hours: 2));
        await pumpHome(t);

        await t.tap(endEarly);
        await t.pump(const Duration(milliseconds: 400));
        await t.tap(endShift); // the dialog's button
        await t.pump(const Duration(milliseconds: 400));

        verify(() => clockBloc.add(any(that: isA<ClockOutRequested>())))
            .called(1);
      });

      testWidgets('a shift inside the grace period says it will not be saved',
          (t) async {
        current = shiftAt(const Duration(minutes: 3));
        await pumpHome(t);

        await t.tap(endEarly);
        await t.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('will not be saved'), findsOneWidget);
      });
    });

    group('Change start time', () {
      testWidgets('opens a time picker; cancelling changes nothing', (t) async {
        current = shiftAt(const Duration(hours: 2));
        await pumpHome(t);

        await t.tap(changeStart);
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(Dialog), findsOneWidget);

        await t.tap(find.text('Cancel'));
        await t.pump(const Duration(milliseconds: 500));
        verifyNever(() => clockBloc.add(any(that: isA<ClockInTimeEdited>())));
      });

      testWidgets('OK sends the picked time as the new clock-in', (t) async {
        final since = DateTime.now().subtract(const Duration(hours: 2));
        current = shiftAt(const Duration(hours: 2));
        await pumpHome(t);

        await t.tap(changeStart);
        await t.pump(const Duration(milliseconds: 500));
        await t.tap(find.text('OK')); // the picker starts on the clock-in time
        await t.pump(const Duration(milliseconds: 500));

        final sent = verify(() => clockBloc.add(captureAny(
                that: isA<ClockInTimeEdited>()))).captured;
        expect(sent, hasLength(1));
        final edited = (sent.single as ClockInTimeEdited).newTime;
        expect(edited.hour, since.hour);
        expect(edited.minute, since.minute);
        expect(edited.isAfter(DateTime.now()), isFalse);
      });
    });

    group('shift over', () {
      testWidgets('the End shift sign and the countdown to the next alarm',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4, seconds: 5));
        await pumpHome(t);

        expect(endShift, findsOneWidget);
        expect(nextAlarm, findsOneWidget);
        expect(find.text('4 min 5sec'), findsOneWidget);
        // The rest of the running screen is gone.
        expect(endEarly, findsNothing);
        expect(find.text('remaining'), findsNothing);
        expect(stopAlarm, findsNothing);
      });

      testWidgets('the whole screen sits 40 px lower than in Figma: the '
          'button, the sign and the countdown', (t) async {
        current = shiftAt(over,
            nextAlarmIn: const Duration(minutes: 30, seconds: 15));
        await pumpHome(t);
        Finder art(Finder label) => find
            .descendant(
                of: find
                    .ancestor(of: label, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first;

        // Figma: sign top 187.6; "Next alarm in" at 401 and the countdown at 436.
        expect(t.getTopLeft(art(endShift)).dy, closeTo(187.586 + 40, 1));
        expect(t.getCenter(nextAlarm).dy, closeTo(401 + 40, 3));
        expect(t.getCenter(find.text('30 min 15sec')).dy, closeTo(436 + 40, 3));
        // The button above the sign moved with it (it was at y 116 – 160).
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(116 + 40, 2));
        // The countdown still ends well above the caption on the ring.
        expect(t.getBottomLeft(find.text('30 min 15sec')).dy, lessThan(520));
      });

      testWidgets('"Change start time" is still there, above the sign',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4));
        await pumpHome(t);

        expect(changeStart, findsOneWidget);
        // The button's art, and the sign's.
        final pill = find
            .descendant(
                of: find
                    .ancestor(of: changeStart, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first;
        final sign = find
            .descendant(
                of: find
                    .ancestor(of: endShift, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first;
        // Above the sign with room to spare (28 px), not over or behind it...
        final gap = t.getTopLeft(sign).dy - t.getBottomLeft(pill).dy;
        expect(gap, closeTo(28, 1));
        // ...and below the top bar.
        expect(t.getTopLeft(pill).dy,
            greaterThan(t.getBottomLeft(find.byType(LiveClockTopBar)).dy));
        // Nothing of the sign covers any of the button.
        expect(t.getRect(pill).overlaps(t.getRect(sign)), isFalse);
        // Same size as on the running screen (1.4 × Figma's 12).
        expect(t.widget<Text>(changeStart).style!.fontSize,
            closeTo(12 * 1.4, 0.01));
      });

      testWidgets('it can be used: pick a time and the shift is corrected',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4));
        await pumpHome(t);

        await t.tap(changeStart);
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(Dialog), findsOneWidget);
        await t.tap(find.text('OK'));
        await t.pump(const Duration(milliseconds: 500));

        verify(() => clockBloc.add(any(that: isA<ClockInTimeEdited>())))
            .called(1);
      });

      testWidgets('correcting the time can bring the running screen back',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4));
        await pumpHome(t);
        expect(endShift, findsOneWidget);
        expect(endEarly, findsNothing);

        // The bloc reports the new start: 2 h ago, so 6 h are left.
        emit(shiftAt(const Duration(hours: 2)));
        await play(t, const Duration(milliseconds: 500));
        expect(endShift, findsNothing);
        expect(endEarly, findsOneWidget);
        expect(changeStart, findsOneWidget); // now the running screen's own
        expect(find.text('6 hours'), findsOneWidget);
      });

      testWidgets('after an app restart the countdown is still there '
          '(worked out from the clock, the bloc does not know it yet)',
          (t) async {
        current = shiftAt(const Duration(hours: 8, minutes: 7));
        await pumpHome(t);

        expect(nextAlarm, findsOneWidget);
        // 15 min alarm repeat: the next one is 8 minutes after the end.
        expect(find.textContaining(RegExp(r'^\d+ min \d+sec$')), findsOneWidget);
      });

      testWidgets('tapping End shift clocks out, once even if tapped twice',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4));
        await pumpHome(t);

        await t.tap(endShift);
        await t.pump();
        await t.tap(endShift, warnIfMissed: false);
        await t.pump();

        verify(() => clockBloc.add(any(that: isA<ClockOutRequested>())))
            .called(1);
      });

      testWidgets('the sign goes when the shift ends, and the UFO comes home',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 4));
        await pumpHome(t);
        await t.tap(endShift);
        await t.pump();

        emit(idle());
        await play(t, const Duration(milliseconds: 600));
        expect(endShift, findsNothing);
        expect(nextAlarm, findsNothing);
        // The existing clock-out sequence runs: the Start Shift card is back.
        await play(t, const Duration(milliseconds: 4500));
        expect(startShift, findsOneWidget);
      });
    });

    group('alarm ringing', () {
      testWidgets('the Stop alarm sign, without the countdown', (t) async {
        current = shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);

        expect(stopAlarm, findsOneWidget);
        expect(endShift, findsNothing);
        final opacity = t.widget<AnimatedOpacity>(find.ancestor(
            of: nextAlarm, matching: find.byType(AnimatedOpacity)));
        expect(opacity.opacity, 0);
        // It is the same sign, 40 px lower than Figma's (top at 187.6).
        final sign = find
            .descendant(
                of: find
                    .ancestor(of: stopAlarm, matching: find.byType(GestureDetector))
                    .first,
                matching: find.byType(Image))
            .first;
        expect(t.getTopLeft(sign).dy, closeTo(187.586 + 40, 1));
        // While it rings the only job is to stop it: no "Change start time".
        expect(changeStart, findsNothing);
        expect(endEarly, findsNothing);
      });

      testWidgets('"Change start time" goes while the alarm rings and comes '
          'back when it is stopped', (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);
        expect(changeStart, findsOneWidget);

        // The alarm starts ringing: the button fades away.
        emit(shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10)));
        await play(t, const Duration(milliseconds: 500));
        expect(stopAlarm, findsOneWidget);
        expect(changeStart, findsNothing);

        // It is stopped: the button is back above the End shift sign.
        emit(shiftAt(over, nextAlarmIn: const Duration(minutes: 10)));
        await play(t, const Duration(milliseconds: 500));
        expect(endShift, findsOneWidget);
        expect(changeStart, findsOneWidget);
      });

      testWidgets('Stop alarm silences it, then the sign becomes End shift',
          (t) async {
        current = shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);

        await t.tap(stopAlarm);
        await t.pump();
        verify(() => clockBloc.add(any(that: isA<AlarmStopRequested>())))
            .called(1);
        // Stopping the alarm does not end the shift.
        verifyNever(() => clockBloc.add(any(that: isA<ClockOutRequested>())));

        // The bloc reports the alarm stopped; the shift is still running.
        emit(shiftAt(over, nextAlarmIn: const Duration(minutes: 10)));
        await play(t, const Duration(milliseconds: 500));
        expect(stopAlarm, findsNothing);
        expect(endShift, findsOneWidget);
        final opacity = t.widget<AnimatedOpacity>(find.ancestor(
            of: nextAlarm, matching: find.byType(AnimatedOpacity)));
        expect(opacity.opacity, 1);
        expect(find.text('10 min 0sec'), findsOneWidget);

        // And that button ends the shift.
        await t.tap(endShift);
        await t.pump();
        verify(() => clockBloc.add(any(that: isA<ClockOutRequested>())))
            .called(1);
      });

      testWidgets('an alarm cannot be missed on the Night side: the scene '
          'returns to Day', (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        await swipeUp(t);
        expect(changeStart, findsNothing); // Night: the Day panel is away

        emit(shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10)));
        await play(t, const Duration(milliseconds: 2000));
        expect(stopAlarm, findsOneWidget);
      });
    });

    testWidgets('on the Night side the panel is away, and back on Day',
        (t) async {
      current = shiftAt(const Duration(hours: 1));
      await pumpHome(t);
      expect(changeStart, findsOneWidget);

      await swipeUp(t);
      expect(changeStart, findsNothing);

      final g = await t.startGesture(const Offset(300, 400));
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, 100));
      await g.up();
      await play(t, const Duration(milliseconds: 1600));
      expect(changeStart, findsOneWidget);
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
