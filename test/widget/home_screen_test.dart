import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/screens/home_screen.dart';
import 'package:clock_app/features/clock/widgets/scene/caption_pool.dart';
import 'package:clock_app/features/clock/widgets/scene/curved_text.dart';
import 'package:clock_app/features/clock/widgets/scene/scene_layout.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_caption.dart';
import 'package:clock_app/features/clock/widgets/scene/sliding_arrows.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_panel.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

  Future<void> pumpHome(WidgetTester tester,
      {VoidCallback? onSettings, VoidCallback? onCalendar}) async {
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
        child: HomeScreen(
          onSettingsTap: onSettings ?? () {},
          onCalendarTap: onCalendar ?? () {},
        ),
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

    // The screens' coordinates are design pixels AS THEY LOOK ON THE REFERENCE
    // PHONE (SceneLayout.toReferencePhone, a Galaxy A55: 384 × 832 dp), so
    // absolute positions are checked on a phone of that height (840.67 design
    // pixels at this width), where they sit exactly at their coordinates.
    const ref = SceneLayout.referenceDesignHeight;
    Future<void> onReferencePhone(WidgetTester t) async {
      t.view.physicalSize = const Size(388 * 2, ref * 2);
      await t.pump();
    }

    group('looks the same on every phone: follows the screen height', () {
      // Each screen is one block whose top edge sits at the same SHARE of the
      // screen's height as on the reference phone (top = topEdge × height /
      // 840.67 at this width); everything in the block moves by the same
      // amount. So a taller phone puts it lower, a shorter one higher.
      double shiftFor(double topEdge, double height) =>
          topEdge * (height / ref - 1);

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

      testWidgets('the running screen follows the screen height, as one block',
          (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        await onReferencePhone(t);

        List<double> ys() => [
              t.getTopLeft(art(changeStart)).dy,
              t.getCenter(find.textContaining('Shift started at ')).dy,
              t.getCenter(find.text('1 hour 31 min')).dy,
              t.getCenter(find.text('remaining')).dy,
              t.getTopLeft(art(endEarly)).dy,
            ];
        final normal = ys();
        final topEdge = normal.first; // the top of the block (its button)

        await resize(t, 900); // taller: the whole block is lower
        expect(ys(), [
          for (final y in normal) closeTo(y + shiftFor(topEdge, 900), 0.5)
        ]);
        expect(ys().first, closeTo(topEdge * 900 / ref, 0.5)); // same share

        await resize(t, 780); // shorter: the whole block is higher
        expect(ys(), [
          for (final y in normal) closeTo(y + shiftFor(topEdge, 780), 0.5)
        ]);
        expect(ys().first, closeTo(topEdge * 780 / ref, 0.5));
      });

      testWidgets('the End shift screen follows the screen height, as one '
          'block', (t) async {
        current = shiftAt(over,
            nextAlarmIn: const Duration(minutes: 30, seconds: 15));
        await pumpHome(t);
        await onReferencePhone(t);

        List<double> ys() => [
              t.getTopLeft(art(changeStart)).dy,
              t.getTopLeft(art(endShift)).dy,
              t.getCenter(nextAlarm).dy,
              t.getCenter(find.text('30 min 15sec')).dy,
            ];
        final normal = ys();
        final topEdge = normal.first; // the "Change start time" button

        await resize(t, 900);
        expect(ys(), [
          for (final y in normal) closeTo(y + shiftFor(topEdge, 900), 0.5)
        ]);

        await resize(t, 780);
        expect(ys(), [
          for (final y in normal) closeTo(y + shiftFor(topEdge, 780), 0.5)
        ]);

        // The button keeps its gap to the sign: 28 px × the width scale (1).
        final gap = t.getTopLeft(art(endShift)).dy -
            t.getBottomLeft(art(changeStart)).dy;
        expect(gap, closeTo(28, 0.5));
      });

      testWidgets('so does the Stop alarm sign', (t) async {
        current = shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);
        await onReferencePhone(t);

        final normal = t.getTopLeft(art(stopAlarm)).dy;
        // Its block's top edge is the (hidden) button above the sign: 28 px
        // and a 1.4 × 31 px button above the sign's top.
        final topEdge = normal - 28 - 30.968 * 1.4;
        await resize(t, 900);
        expect(t.getTopLeft(art(stopAlarm)).dy,
            closeTo(normal + shiftFor(topEdge, 900), 0.5));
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
        await onReferencePhone(t);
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

      testWidgets('a wider phone: the top bar is taller (it scales with the '
          'width), and the floor follows it', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        statusBar(t, 48);
        t.view.physicalSize = const Size(776 * 2, 500 * 2); // twice as wide
        await t.pump();

        final bar = t.getSize(find.byType(LiveClockTopBar)).height;
        expect(bar, closeTo(AppDimensions.topBarHeight * 2, 0.5));
        final wideFloor = 48 + bar + ShiftPanel.topBarGap;
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(wideFloor, 0.5));
        expect(t.getTopLeft(art(changeStart)).dy,
            greaterThanOrEqualTo(
                t.getBottomLeft(find.byType(LiveClockTopBar)).dy +
                    ShiftPanel.topBarGap - 0.5));
      });

      testWidgets('a phone with room is not affected by the floor', (t) async {
        current = shiftAt(const Duration(hours: 6, minutes: 29));
        await pumpHome(t);
        await onReferencePhone(t);
        final noBar = t.getTopLeft(art(changeStart)).dy;

        statusBar(t, 48);
        await t.pump();
        expect(t.getTopLeft(art(changeStart)).dy, closeTo(noBar, 0.5));

        await resize(t, 900); // taller: the same share of the height
        expect(t.getTopLeft(art(changeStart)).dy,
            closeTo(noBar * 900 / ref, 0.5));
      });

      testWidgets('a short phone: the End shift screen stops under the top '
          'bar too, and the sign does not jump when an alarm starts',
          (t) async {
        current = shiftAt(over, nextAlarmIn: const Duration(minutes: 10));
        await pumpHome(t);
        await onReferencePhone(t);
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
        await onReferencePhone(t);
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
        await onReferencePhone(t);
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
        await onReferencePhone(t);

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

    group('the swipe hints', () {
      // Day: the sliding arrows ("statistics"). Night: the strip with six
      // chevrons ("swipe down for shifts").
      final dayLabel = find.text('statistics');
      final nightLabel = find.text('shift');
      Finder arrow(int i) => find.byKey(ValueKey('sliding-arrow-$i'));
      Finder nightArrow(int i) =>
          find.byKey(ValueKey('sliding-arrow-night-$i'));
      // How far above Figma's place both sets of arrows sit.
      const lift = SlidingArrows.liftUp;

      Future<void> resize(WidgetTester t, double height) async {
        t.view.physicalSize = Size(388 * 2, height * 2);
        await t.pump();
      }

      testWidgets('always there on the Day scene: also before a shift starts',
          (t) async {
        await pumpHome(t); // idle: the Start Shift card
        await play(t, const Duration(milliseconds: 300));
        expect(startShift, findsOneWidget);

        expect(dayLabel, findsOneWidget);
        for (var i = 0; i < 3; i++) {
          expect(arrow(i), findsOneWidget);
        }
        expect(arrow(3), findsNothing); // three arrows, not more
        expect(nightLabel, findsNothing); // the other hint is for Night
      });

      testWidgets('on every Day screen: running, End shift and Stop alarm',
          (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        await play(t, const Duration(milliseconds: 100));
        expect(dayLabel, findsOneWidget);
        expect(arrow(0), findsOneWidget);
        // Iceland 16, white at 60 % (Figma's 62 %, rounded).
        final style = t.widget<Text>(dayLabel).style!;
        expect(style.fontFamily, 'Iceland');
        expect(style.fontSize, 16);
        expect(style.color!.a, closeTo(0.60, 0.01));

        emit(shiftAt(over, nextAlarmIn: const Duration(minutes: 5)));
        await play(t, const Duration(milliseconds: 500));
        expect(endShift, findsOneWidget);
        expect(dayLabel, findsOneWidget);

        emit(shiftAt(over,
            ringing: true, nextAlarmIn: const Duration(minutes: 5)));
        await play(t, const Duration(milliseconds: 500));
        expect(stopAlarm, findsOneWidget);
        expect(dayLabel, findsOneWidget);
      });

      testWidgets('the Day hint shows only while the UFO is parked: hidden '
          'from Start Shift until it lands, and from End shift until the '
          'Start Shift card is back', (t) async {
        double? dayOpacity() {
          final f =
              find.ancestor(of: dayLabel, matching: find.byType(Opacity));
          return f.evaluate().isEmpty ? null : t.widget<Opacity>(f.first).opacity;
        }

        // Idle: the UFO sits above the Start Shift card, the hint is there.
        await pumpHome(t);
        expect(startShift, findsOneWidget);
        expect(dayOpacity(), 1);

        // Start Shift: it is gone as soon as the UFO takes off, stays gone
        // while it flies in (it lands at ~2.6 s of the 3 s intro) ...
        emit(shiftAt(const Duration(minutes: 1)));
        await play(t, const Duration(milliseconds: 300));
        expect(dayLabel, findsNothing, reason: '0.3 s: taking off');
        for (var ms = 600; ms <= 2500; ms += 300) {
          await play(t, const Duration(milliseconds: 300));
          expect(dayLabel, findsNothing, reason: 'flying, ${ms + 300} ms');
        }
        // ... and is back once it has landed and the timer is there.
        await play(t, const Duration(milliseconds: 1200));
        expect(changeStart, findsOneWidget);
        expect(dayLabel, findsOneWidget);
        expect(dayOpacity(), 1);

        // End shift (the shift is over: the UFO laps, then flies home): gone
        // for the lap and the flight...
        emit(idle());
        await play(t, const Duration(milliseconds: 400));
        expect(dayLabel, findsNothing, reason: 'the lap has started');
        for (var i = 1; i <= 10; i++) {
          await play(t, const Duration(milliseconds: 300));
          if (startShift.evaluate().isEmpty) {
            expect(dayLabel, findsNothing, reason: 'UFO away, ${400 + i * 300} ms');
          }
        }
        // ...and back when the Start Shift card is.
        await play(t, const Duration(milliseconds: 1500));
        expect(startShift, findsOneWidget);
        expect(dayLabel, findsOneWidget);
        expect(dayOpacity(), 1);
      });

      testWidgets('a restart in the middle of a shift shows it at once',
          (t) async {
        current = shiftAt(const Duration(hours: 3));
        await pumpHome(t);
        expect(dayLabel, findsOneWidget);
      });

      testWidgets('on the Day scene it is the same whether idle or running',
          (t) async {
        await pumpHome(t);
        final idleTop = t.getTopLeft(arrow(0));
        final idleLabel = t.getCenter(dayLabel);

        emit(shiftAt(const Duration(hours: 1)));
        await play(t, const Duration(seconds: 4));
        expect(t.getTopLeft(arrow(0)), idleTop); // not moved by the shift
        expect(t.getCenter(dayLabel), idleLabel);
      });

      testWidgets('Night: three arrows and "shift", with or without a shift',
          (t) async {
        await pumpHome(t); // idle
        await swipeUp(t);
        expect(nightLabel, findsOneWidget);
        for (var i = 0; i < 3; i++) {
          expect(nightArrow(i), findsOneWidget);
        }
        expect(nightArrow(3), findsNothing);
        expect(dayLabel, findsNothing);
        expect(arrow(0), findsNothing);
      });

      testWidgets('Night: the arrows keep sliding, in the same 2 s loop as Day',
          (t) async {
        await pumpHome(t);
        await swipeUp(t);
        double opacity(int i) => t
            .widget<Opacity>(find.descendant(
                of: nightArrow(i), matching: find.byType(Opacity)))
            .opacity;
        final seen = <List<double>>[];
        for (var i = 0; i < 14; i++) {
          await play(t, const Duration(milliseconds: 250));
          seen.add([for (var a = 0; a < 3; a++) opacity(a)]);
        }
        // They do move...
        expect(seen.toSet().length, greaterThan(3));
        // ...and every value is a valid opacity. (Which arrow is bright when
        // is covered exactly by the unit tests.)
        for (final s in seen) {
          for (final v in s) {
            expect(v, inInclusiveRange(0.0, 1.0));
          }
        }
      });

      testWidgets('a running shift: Night has its own hint, never both',
          (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        expect(dayLabel, findsOneWidget);

        await swipeUp(t);
        expect(nightLabel, findsOneWidget);
        expect(dayLabel, findsNothing);
        expect(arrow(1), findsNothing);
      });

      testWidgets('the arrows slide: the bright one goes top, bottom, middle '
          'in a 2 s loop', (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        double opacity(int i) => t
            .widget<Opacity>(find.descendant(
                of: arrow(i), matching: find.byType(Opacity)))
            .opacity;

        // The start of the loop: the top arrow is brightest, the bottom one
        // the faintest.
        await play(t, const Duration(milliseconds: 50));
        expect(opacity(0), greaterThan(opacity(1)));
        expect(opacity(1), greaterThan(opacity(2)));

        // 41 % of the loop (0.82 s): now the BOTTOM arrow is brightest.
        await play(t, const Duration(milliseconds: 800));
        expect(opacity(2), greaterThan(opacity(0)));
        expect(opacity(2), greaterThan(opacity(1)));

        // 67 % (1.35 s): the MIDDLE one.
        await play(t, const Duration(milliseconds: 500));
        expect(opacity(1), greaterThan(opacity(0)));
        expect(opacity(1), greaterThan(opacity(2)));

        for (var i = 0; i < 3; i++) {
          expect(opacity(i), inInclusiveRange(0.0, 1.0));
        }
      });

      testWidgets('the pictures are only decoration (no touches, hidden from '
          'screen readers), and a swipe that starts on them still works',
          (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        expect(find.ancestor(of: dayLabel, matching: find.byType(IgnorePointer)),
            findsWidgets);
        expect(
            find.ancestor(of: dayLabel, matching: find.byType(ExcludeSemantics)),
            findsWidgets);

        // Start the swipe right on the arrows.
        final g = await t.startGesture(t.getCenter(arrow(1)));
        await g.moveBy(const Offset(0, -30));
        await g.moveBy(const Offset(0, -100));
        await g.up();
        await play(t, const Duration(milliseconds: 1600));
        expect(nightLabel, findsOneWidget);
      });

      group('tapping the arrows (or their word) is a swipe', () {
        final dayTap = find.byKey(const ValueKey('sliding-arrows-tap'));
        final nightTap = find.byKey(const ValueKey('sliding-arrows-tap-night'));

        Future<void> tapAt(WidgetTester t, Finder f) async {
          await t.tapAt(t.getCenter(f));
          await play(t, const Duration(milliseconds: 1600));
        }

        testWidgets('Day: a tap on the arrows takes the scene to Night, as a '
            'swipe up does', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          expect(dayLabel, findsOneWidget);
          await tapAt(t, arrow(1));
          expect(nightLabel, findsOneWidget);
          expect(dayLabel, findsNothing);
          expect(changeStart, findsNothing); // Night: the Day panel is away
        });

        testWidgets('Day: so does a tap on the word', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          await tapAt(t, dayLabel);
          expect(nightLabel, findsOneWidget);
          expect(dayLabel, findsNothing);
        });

        testWidgets('Night: a tap on the arrows or the word takes it back to '
            'Day, as a swipe down does', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          await tapAt(t, arrow(1)); // to Night
          expect(nightLabel, findsOneWidget);
          await tapAt(t, nightArrow(1));
          expect(dayLabel, findsOneWidget);
          expect(nightLabel, findsNothing);
          expect(changeStart, findsOneWidget); // the Day panel is back

          await tapAt(t, dayLabel); // to Night again
          expect(nightLabel, findsOneWidget);
          await tapAt(t, nightLabel);
          expect(dayLabel, findsOneWidget);
        });

        testWidgets('it works before a shift starts too', (t) async {
          await pumpHome(t);
          expect(startShift, findsOneWidget);
          await tapAt(t, arrow(0));
          expect(nightLabel, findsOneWidget);
          await tapAt(t, nightArrow(2));
          expect(dayLabel, findsOneWidget);
          expect(startShift, findsOneWidget);
        });

        testWidgets('it moves the scene exactly as a swipe does: the same '
            'timeline, frame by frame', (t) async {
          /// What is on screen every 100 ms after the gesture: the Day hint,
          /// the Night hint, and the Day panel.
          Future<List<String>> timeline(
              WidgetTester t, Future<void> Function() gesture) async {
            current = shiftAt(const Duration(hours: 1));
            await pumpHome(t);
            await gesture();
            final seen = <String>[];
            for (var i = 0; i < 18; i++) {
              await t.pump(const Duration(milliseconds: 100));
              seen.add('${dayLabel.evaluate().isNotEmpty ? 'D' : '-'}'
                  '${nightLabel.evaluate().isNotEmpty ? 'N' : '-'}'
                  '${changeStart.evaluate().isNotEmpty ? 'P' : '-'}');
            }
            return seen;
          }

          final byTap = await timeline(
              t, () async => t.tapAt(t.getCenter(arrow(1))));
          await t.pumpWidget(const SizedBox()); // start over
          final bySwipe = await timeline(t, () async {
            final g = await t.startGesture(t.getCenter(arrow(1)));
            await g.moveBy(const Offset(0, -30));
            await g.moveBy(const Offset(0, -100));
            await g.up();
          });
          expect(byTap, bySwipe);
          // ...and it did go all the way: Day hint and panel out, Night hint in.
          expect(byTap.first, 'D-P');
          expect(byTap.last, '-N-');
        });

        testWidgets('a tap while the scene is moving turns it around from '
            'where it is, like a swipe the other way', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          // Day → Night, a quarter of the way from arriving: the Night hint
          // is already in (it fades in from 55 % to 73 % of the scene).
          await t.tapAt(t.getCenter(arrow(1)));
          await play(t, AppConstants.sceneDuration * 0.75);
          expect(nightTap, findsOneWidget);
          expect(dayLabel, findsNothing);

          // Tap it: the scene turns round where it is and runs back to Day.
          await t.tapAt(t.getCenter(nightTap));
          await play(t, AppConstants.sceneDuration * 0.3);
          expect(nightLabel, findsNothing); // heading back: well below 55 %
          await play(t, AppConstants.sceneDuration);
          expect(dayLabel, findsOneWidget);
          expect(nightLabel, findsNothing);
        });

        testWidgets('the Night bodies are refreshed when a tap starts the '
            'scene moving to Night, like a swipe', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          clearInteractions(nightStats);
          await t.tapAt(t.getCenter(arrow(1)));
          await t.pump();
          verify(() => nightStats.refresh()).called(1);
        });

        testWidgets('only the arrows and their word count: a tap beside them '
            'does nothing', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          final c = t.getCenter(arrow(1));
          await t.tapAt(Offset(c.dx - 100, c.dy)); // well to the left
          await t.tapAt(Offset(c.dx + 100, c.dy)); // well to the right
          await t.tapAt(Offset(c.dx, c.dy - 60)); // well above
          await play(t, const Duration(milliseconds: 1600));
          expect(dayLabel, findsOneWidget);
          expect(nightLabel, findsNothing);
        });

        testWidgets('the Day hint cannot be tapped while it is hidden (the UFO '
            'is flying)', (t) async {
          await pumpHome(t);
          final where = t.getCenter(arrow(1));
          emit(shiftAt(const Duration(minutes: 1))); // Start Shift: it takes off
          await play(t, const Duration(milliseconds: 600));
          expect(dayLabel, findsNothing);
          expect(dayTap, findsNothing);
          await t.tapAt(where);
          await play(t, const Duration(milliseconds: 1600));
          expect(nightLabel, findsNothing); // still the Day scene
        });

        testWidgets('it is a button for screen readers, with a clear name',
            (t) async {
          final handle = t.ensureSemantics();
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          expect(find.bySemanticsLabel('Show statistics'), findsOneWidget);
          expect(find.bySemanticsLabel('Show shift'), findsNothing);
          // The pictures are not read out as well.
          expect(find.bySemanticsLabel('statistics'), findsNothing);
          await tapAt(t, dayTap);
          expect(find.bySemanticsLabel('Show shift'), findsOneWidget);
          expect(find.bySemanticsLabel('Show statistics'), findsNothing);
          handle.dispose();
        });

        testWidgets('the tap area is easy to hit (at least 48 px) and stays '
            'clear of the End shift early button', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          await onReferencePhone(t); // the phone the screens were tuned on
          final area = t.getRect(dayTap);
          expect(area.width, greaterThanOrEqualTo(48));
          expect(area.height, greaterThanOrEqualTo(48));
          // It holds the arrows and the word.
          expect(area.contains(t.getCenter(arrow(0))), isTrue);
          expect(area.contains(t.getCenter(arrow(2))), isTrue);
          expect(area.contains(t.getCenter(dayLabel)), isTrue);
          // ...and does not cover the button above it.
          final pill = t.getRect(find
              .ancestor(of: endEarly, matching: find.byType(GestureDetector))
              .first);
          expect(area.overlaps(pill), isFalse,
              reason: 'tap area $area, End shift early $pill');
        });

        testWidgets('a tap on End shift early still goes to the button, not '
            'to the arrows', (t) async {
          current = shiftAt(const Duration(hours: 1));
          await pumpHome(t);
          await onReferencePhone(t);
          await t.tapAt(t.getCenter(endEarly));
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
          expect(find.text('End shift early?'), findsOneWidget); // its question
          expect(nightLabel, findsNothing);
          expect(dayLabel, findsOneWidget);
        });
      });

      testWidgets('Figma\'s place for the arrows and their label, anchored to '
          'the bottom like the Earth', (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t); // 388 × 764: Figma's own frame

        // Figma: three 33.5 × 13.2 arrows, 10 px apart from (177.25, 471.25);
        // "statistics" with its middle at (194, 516); both raised by `lift`.
        for (var i = 0; i < 3; i++) {
          final topLeft = t.getTopLeft(arrow(i));
          expect(topLeft.dx, closeTo(177.25, 0.5), reason: 'arrow $i');
          expect(topLeft.dy, closeTo(471.25 - lift + 10 * i, 0.5),
              reason: 'arrow $i');
          expect(t.getSize(arrow(i)).width, closeTo(33.5, 0.1));
          expect(t.getSize(arrow(i)).height, closeTo(13.2, 0.1));
        }
        expect(t.getCenter(dayLabel).dx, closeTo(194, 1));
        expect(t.getCenter(dayLabel).dy, closeTo(516 - lift, 1));

        // Anchored to the bottom, like the Earth: on a taller phone they move
        // down by the extra height, on a shorter one up, so they always keep
        // their distance from the Earth.
        await resize(t, 900);
        expect(t.getTopLeft(arrow(0)).dy, closeTo(471.25 - lift + 136, 0.5));
        expect(t.getCenter(dayLabel).dy, closeTo(516 - lift + 136, 1));
        await resize(t, 700);
        expect(t.getTopLeft(arrow(2)).dy, closeTo(491.25 - lift - 64, 0.5));
        expect(t.getCenter(dayLabel).dy, closeTo(516 - lift - 64, 1));
      });

      testWidgets('it sits higher than Figma has it (the lift), clear of the '
          'ring\'s caption', (t) async {
        expect(lift, greaterThan(0));
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        // The label ends well above the caption on the ring (y ≈ 578 at this
        // size) and the arrows start below the End shift countdown (< 500).
        expect(t.getBottomLeft(dayLabel).dy, lessThan(578 - lift));
      });

      testWidgets('the Day and Night sliders are at the SAME position, arrows '
          'and label together', (t) async {
        await pumpHome(t);
        final day = [
          for (var i = 0; i < 3; i++) t.getTopLeft(arrow(i)),
          t.getCenter(dayLabel),
        ];
        await swipeUp(t);
        final night = [
          for (var i = 0; i < 3; i++) t.getTopLeft(nightArrow(i)),
          t.getCenter(nightLabel),
        ];
        for (var i = 0; i < day.length; i++) {
          expect(night[i].dx, closeTo(day[i].dx, 0.01), reason: 'item $i');
          expect(night[i].dy, closeTo(day[i].dy, 0.01), reason: 'item $i');
        }
      });

      testWidgets('Night: Figma\'s place for the arrows and "shift", turned '
          'over, raised by the lift', (t) async {
        await pumpHome(t); // 388 × 764: Figma's own frame
        await swipeUp(t);

        // The same place as the Day slider (arrows and label together): arrows from (177.25, 471.25), 10 px apart; "shift" with its
        // middle at (194, 516); both raised by `lift`.
        for (var i = 0; i < 3; i++) {
          final topLeft = t.getTopLeft(nightArrow(i));
          expect(topLeft.dx, closeTo(177.25, 0.5), reason: 'arrow $i');
          expect(topLeft.dy, closeTo(471.25 - lift + 10 * i, 0.5),
              reason: 'arrow $i');
        }
        expect(t.getCenter(nightLabel).dx, closeTo(194, 1));
        expect(t.getCenter(nightLabel).dy, closeTo(516 - lift, 1));

        // Pointing down: the arrow is turned half a turn.
        final turn = t
            .widget<Transform>(find
                .descendant(of: nightArrow(0), matching: find.byType(Transform))
                .first)
            .transform;
        expect(turn.storage[0], closeTo(-1, 1e-6)); // cos(180°)
        expect(turn.storage[5], closeTo(-1, 1e-6));
      });

      testWidgets('Day arrows point up: not turned', (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        final turn = t
            .widget<Transform>(find
                .descendant(of: arrow(0), matching: find.byType(Transform))
                .first)
            .transform;
        expect(turn.storage[0], closeTo(1, 1e-6));
        expect(turn.storage[5], closeTo(1, 1e-6));
      });

      testWidgets('it uses the exported art', (t) async {
        current = shiftAt(const Duration(hours: 1));
        await pumpHome(t);
        // (The top bar's glass buttons are SVG too: only the arrows count.)
        Set<String> art() => t
            .widgetList<SvgPicture>(find.descendant(
                of: find.byType(SlidingArrows),
                matching: find.byType(SvgPicture)))
            .map((w) => w.bytesLoader)
            .whereType<SvgAssetLoader>()
            .map((l) => l.assetName)
            .toSet();

        // Day: Figma's sliding arrow, and nothing of the old strips.
        expect(art(), {'assets/icons/sliding_arrow.svg'});
        await swipeUp(t);
        // Night: the same arrow, turned over.
        expect(art(), {'assets/icons/sliding_arrow.svg'});
        expect(nightArrow(0), findsOneWidget);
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

  group('the top bar: the Alarm button is the alarm toggle', () {
    final alarmButton = find.byWidgetPredicate(
        (w) => w is GlassButton && w.icon == GlassIcon.alarm);
    bool lit(WidgetTester t) => t.widget<GlassButton>(alarmButton).lit;

    testWidgets('the four glass buttons are on the home screen, instead of '
        'the old icons', (t) async {
      await pumpHome(t);
      expect(find.byType(GlassTopBar), findsOneWidget);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
      expect(find.bySemanticsLabel('Calendar'), findsOneWidget);
      expect(alarmButton, findsOneWidget);
      expect(find.byType(AppTopBar), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
      expect(find.byIcon(Icons.calendar_month_rounded), findsNothing);
    });

    testWidgets('Settings and Calendar open their screens', (t) async {
      var settings = 0, calendar = 0;
      await pumpHome(t,
          onSettings: () => settings++, onCalendar: () => calendar++);
      await t.tap(find.bySemanticsLabel('Settings'));
      await t.tap(find.bySemanticsLabel('Calendar'));
      expect([settings, calendar], [1, 1]);
    });

    testWidgets('alarm off: unlit; tapping it asks the bloc to turn the '
        'alarm on', (t) async {
      await pumpHome(t);
      expect(lit(t), isFalse);
      await t.tap(alarmButton);
      await t.pump();
      verify(() => clockBloc.add(
              any(that: isA<AlarmToggled>().having((e) => e.enabled, 'on', true))))
          .called(1);
    });

    testWidgets('alarm on: lit; tapping it asks the bloc to turn it off',
        (t) async {
      current = ClockIdle(currentTime: DateTime(2026, 11, 24, 9), alarmEnabled: true);
      await pumpHome(t);
      expect(lit(t), isTrue);
      await t.tap(alarmButton);
      await t.pump();
      verify(() => clockBloc.add(
              any(that: isA<AlarmToggled>().having((e) => e.enabled, 'on', false))))
          .called(1);
    });

    testWidgets('it follows the bloc: lit as soon as the alarm is switched '
        'on, with or without a shift', (t) async {
      await pumpHome(t);
      expect(lit(t), isFalse);

      emit(ClockIdle(currentTime: DateTime(2026, 11, 24, 9), alarmEnabled: true));
      await t.pump(GlassButton.switchDuration * 2);
      expect(lit(t), isTrue);

      emit(ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(const Duration(hours: 1)),
        remaining: const Duration(hours: 7),
        alarmEnabled: true,
      ));
      await t.pump(GlassButton.switchDuration * 2);
      expect(lit(t), isTrue);

      emit(ClockActive(
        currentTime: DateTime.now(),
        clockedInAt: DateTime.now().subtract(const Duration(hours: 1)),
        remaining: const Duration(hours: 7),
      ));
      await t.pump(GlassButton.switchDuration * 2);
      expect(lit(t), isFalse);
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
