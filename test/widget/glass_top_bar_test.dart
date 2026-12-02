import 'dart:io';

import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const accent = Color(0xFFE91E63);

  Future<void> pumpBar(
    WidgetTester t, {
    bool alarmOn = true,
    double width = 388,
    Color color = accent,
    List<String>? taps,
    String time = '3:33 pm',
  }) async {
    await t.runAsync(() async {
      final iceland = FontLoader('Iceland')
        ..addFont(Future.value(ByteData.sublistView(
            File('assets/fonts/Iceland-Regular.ttf').readAsBytesSync())));
      await iceland.load();
    });
    t.view.physicalSize = Size(width * 2, 400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: ThemeData(colorScheme: ColorScheme.dark(primary: color)),
      home: Scaffold(
        body: Column(children: [
          GlassTopBar(
            timeLabel: time,
            alarmOn: alarmOn,
            onSettingsTap: () => taps?.add('settings'),
            onAlarmTap: () => taps?.add('alarm'),
            onCalendarTap: () => taps?.add('calendar'),
          ),
        ]),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
  }

  Finder button(String label) => find.bySemanticsLabel(label);

  group('GlassTopBar', () {
    testWidgets('has the four buttons: Settings, the clock, Alarm and '
        'Calendar', (t) async {
      await pumpBar(t);
      expect(button('Settings'), findsOneWidget);
      expect(button('Alarm'), findsOneWidget);
      expect(button('Calendar'), findsOneWidget);
      expect(find.text('3:33 pm'), findsOneWidget);
    });

    testWidgets('each button reports its tap', (t) async {
      final taps = <String>[];
      await pumpBar(t, taps: taps);
      await t.tap(button('Settings'));
      await t.tap(button('Alarm'));
      await t.tap(button('Calendar'));
      expect(taps, ['settings', 'alarm', 'calendar']);
    });

    testWidgets('every button is at least a 48 px target', (t) async {
      await pumpBar(t, width: 360); // a narrow phone
      for (final label in ['Settings', 'Alarm', 'Calendar']) {
        final size = t.getSize(button(label));
        expect(size.width, greaterThanOrEqualTo(48), reason: label);
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
      }
    });

    testWidgets('it is laid out as in Figma, scaled with the screen\'s width',
        (t) async {
      await pumpBar(t);
      Offset topLeft(String l) => t.getTopLeft(button(l));
      // Figma's 388 × 764 frame: gear (23, 14), alarm (242, 15), calendar
      // (308, 15); the buttons are 57 × 54.
      expect(topLeft('Settings'), const Offset(23, 14));
      expect(topLeft('Alarm'), const Offset(242, 15));
      expect(topLeft('Calendar'), const Offset(308, 15));
      expect(t.getSize(button('Settings')), const Size(57, 54));
      // The clock sits between Settings and Alarm.
      expect(t.getCenter(find.text('3:33 pm')).dx, closeTo(88 + 145.5 / 2, 1));

      await pumpBar(t, width: 776); // twice as wide: everything twice as big
      expect(t.getSize(button('Settings')).width, closeTo(114, 0.5));
      expect(t.getTopLeft(button('Calendar')).dx, closeTo(616, 0.5));
    });

    testWidgets('its height is AppDimensions.topBarHeight, scaled with the '
        'width', (t) async {
      await pumpBar(t);
      expect(t.getSize(find.byType(GlassTopBar)).height,
          AppDimensions.topBarHeight);
      await pumpBar(t, width: 776);
      expect(t.getSize(find.byType(GlassTopBar)).height,
          AppDimensions.topBarHeight * 2);
    });

    testWidgets('the Alarm button says whether the alarm is on', (t) async {
      final handle = t.ensureSemantics();
      await pumpBar(t, alarmOn: true);
      expect(
          t.getSemantics(button('Alarm')),
          matchesSemantics(
              label: 'Alarm',
              isButton: true,
              hasToggledState: true,
              isToggled: true,
              hasTapAction: true));
      await pumpBar(t, alarmOn: false);
      expect(
          t.getSemantics(button('Alarm')),
          matchesSemantics(
              label: 'Alarm',
              isButton: true,
              hasToggledState: true,
              isToggled: false,
              hasTapAction: true));
      handle.dispose();
    });
  });

  group('the colours are the user\'s accent colour', () {
    /// How the SVG pictures of one button are painted (icon and glow layers).
    Set<ColorFilter> inks(WidgetTester t, String label) => t
        .widgetList<SvgPicture>(find.descendant(
            of: find.ancestor(
                of: button(label), matching: find.byType(GlassButton)),
            matching: find.byType(SvgPicture)))
        .map((w) => w.colorFilter!)
        .toSet();

    ColorFilter ink(Color c) => ColorFilter.mode(c, BlendMode.srcIn);

    /// A lit icon: the accent itself, and the accent again, fainter, for the
    /// two layers of its glow. Nothing of Figma's cyan.
    Set<ColorFilter> litInks(Color c) => {
          ink(c),
          ink(c.withValues(alpha: GlassGlyph.wideAlpha)),
          ink(c.withValues(alpha: GlassGlyph.tightAlpha)),
        };

    testWidgets('the icons and their glow: the accent', (t) async {
      await pumpBar(t);
      for (final label in ['Settings', 'Alarm', 'Calendar']) {
        expect(inks(t, label), litInks(accent), reason: label);
      }
    });

    testWidgets('they follow a new accent colour', (t) async {
      const green = Color(0xFF4CAF50);
      await pumpBar(t, color: green);
      for (final label in ['Settings', 'Alarm', 'Calendar']) {
        expect(inks(t, label), litInks(green), reason: label);
      }
    });

    testWidgets('the clock\'s digits are the accent too', (t) async {
      await pumpBar(t);
      expect(t.widget<Text>(find.text('3:33 pm')).style!.color, accent);
    });

    testWidgets('the Alarm button off is graphite with a grey icon: no '
        'accent, no glow', (t) async {
      await pumpBar(t, alarmOn: false);
      expect(inks(t, 'Alarm'), {ink(AppColors.glassIconOff)});
      // The others stay lit.
      expect(inks(t, 'Settings'), litInks(accent));
    });
  });

  group('the glass looks', () {
    test('lit glass takes the accent: glow, light along the bottom, bottom '
        'of the glass', () {
      final look = GlassLook.lit(accent);
      expect(look.edgeLight, accent);
      expect(look.shadows.first.color.withValues(alpha: 1), accent);
      // Its bottom stop is the dark glass with a little accent in it.
      expect(look.fill.last, isNot(AppColors.glassLower));
    });

    test('with Figma\'s own cyan it gives Figma\'s colours (the rim and the '
        'bottom of the glass)', () {
      const cyan = Color(0xFF30D8FF);
      final rim = GlassLook.rimOf(cyan);
      // Figma: rgba(222, 249, 255, 0.9)
      expect((rim.r * 255).round(), closeTo(222, 3));
      expect((rim.g * 255).round(), closeTo(249, 3));
      expect((rim.b * 255).round(), 255);
      expect(rim.a, closeTo(0.9, 0.01));
      final bottom = GlassLook.lit(cyan).fill.last;
      // Figma: rgb(9, 44, 59)
      expect((bottom.r * 255).round(), closeTo(9, 5));
      expect((bottom.g * 255).round(), closeTo(44, 5));
      expect((bottom.b * 255).round(), closeTo(59, 5));
    });

    test('unlit glass has no accent in it at all', () {
      final look = GlassLook.unlit();
      expect(look.edgeLight, isNull);
      expect(look.shadows.length, 1);
    });

    test('a look is compared by value (a rebuild does not repaint)', () {
      expect(GlassLook.lit(accent), GlassLook.lit(accent));
      expect(GlassLook.lit(accent), isNot(GlassLook.lit(Colors.green)));
      expect(GlassLook.lit(accent), isNot(GlassLook.unlit()));
      expect(GlassLook.lit(accent).hashCode, GlassLook.lit(accent).hashCode);
    });
  });
}
