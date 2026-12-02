import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/common_widgets/common_widgets.dart';
import 'package:clock_app/core/constants/constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/features/calendar/bloc/calendar_bloc.dart';
import 'package:clock_app/features/calendar/screens/calendar_screen.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/memory_bank_repository.dart';

class _MockGetLogs extends Mock implements GetLogsUseCase {}

class _MockLogRepository extends Mock implements LogRepository {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

/// The Light look: what the palette holds, what [ScreenTheme] does, and that
/// the calendar draws the light cats in it.
void main() {
  group('AppPalette', () {
    test('dark is exactly the colours the screens always had', () {
      const p = AppPalette.dark;
      expect(p.isLight, isFalse);
      expect(p.screen, AppColors.calendarBackground);
      expect(p.header, AppColors.agendaHeader);
      expect(p.row, AppColors.agendaRow);
      expect(p.card, AppColors.settingCard);
      expect(p.field, AppColors.popupField);
      expect(p.cancel, AppColors.popupCancel);
      expect(p.text, AppColors.textPrimary);
      expect(p.textSoft, AppColors.calendarText);
      expect(p.detail, AppColors.calendarTextSecondary);
    });

    test('light is a soft off-white screen with near-black text', () {
      const p = AppPalette.light;
      expect(p.isLight, isTrue);
      expect(p.screen, isNot(const Color(0xFFFFFFFF)));
      expect(p.screen.computeLuminance(), greaterThan(0.9));
      expect(p.text.computeLuminance(), lessThan(0.05));
    });

    testWidgets('a screen with no theme of its own is dark', (tester) async {
      late AppPalette seen;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          seen = AppPalette.of(context);
          return const SizedBox();
        }),
      ));
      expect(seen.isLight, isFalse);
    });
  });

  group('ScreenTheme', () {
    Future<AppPalette> paletteUnder(WidgetTester tester, bool light) async {
      late AppPalette seen;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(
            colorScheme: const ColorScheme.dark(primary: Color(0xFF3685DF))),
        home: ScreenTheme(
          light: light,
          child: Builder(builder: (context) {
            seen = AppPalette.of(context);
            return const SizedBox();
          }),
        ),
      ));
      return seen;
    }

    testWidgets('light gives its screen the light palette', (tester) async {
      expect((await paletteUnder(tester, true)).isLight, isTrue);
    });

    testWidgets('dark leaves it dark', (tester) async {
      expect((await paletteUnder(tester, false)).isLight, isFalse);
    });

    testWidgets('keeps the user\'s accent colour, on a light Material theme',
        (tester) async {
      late ThemeData theme;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(
            colorScheme: const ColorScheme.dark(primary: Color(0xFF3685DF))),
        home: ScreenTheme(
          light: true,
          child: Builder(builder: (context) {
            theme = Theme.of(context);
            return const SizedBox();
          }),
        ),
      ));
      expect(theme.colorScheme.primary, const Color(0xFF3685DF));
      expect(theme.colorScheme.brightness, Brightness.light);
    });

    testWidgets('light gives stock widgets dark text, not the dark base\'s white',
        (tester) async {
      late ThemeData theme;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(
            colorScheme: const ColorScheme.dark(primary: Color(0xFF3685DF))),
        home: ScreenTheme(
          light: true,
          child: Builder(builder: (context) {
            theme = Theme.of(context);
            return const SizedBox();
          }),
        ),
      ));
      expect(theme.textTheme.bodyLarge?.color, AppPalette.light.text);
      expect(theme.primaryTextTheme.bodyLarge?.color, AppPalette.light.text);
    });

    testWidgets('the date range picker draws dark day numbers in light',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(
            colorScheme: const ColorScheme.dark(primary: Color(0xFF3685DF))),
        home: ScreenTheme(
          light: true,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDateRangePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                initialDateRange: DateTimeRange(
                    start: DateTime(2026, 11, 3), end: DateTime(2026, 11, 3)),
              ),
              child: const SizedBox(),
            ),
          ),
        ),
      ));
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      final day = tester.widget<RichText>(find.descendant(
        of: find.text('10').first,
        matching: find.byType(RichText),
      ));
      expect(day.text.style?.color?.computeLuminance(), lessThan(0.5));
    });
  });

  group('CatAssets.themed', () {
    // (lives with the other cat tests' subject, see cat_assets_test.dart)
    testWidgets('the calendar draws light cats in Light and dark in Dark',
        (tester) async {
      final getLogs = _MockGetLogs();
      final settings = _MockSettingsBloc();
      when(() => settings.state).thenReturn(const SettingsLoaded(
        accentColor: Color(0xFF3685DF),
        is12HourFormat: true,
        alarmDelayMinutes: 15,
      ));
      when(() => getLogs()).thenAnswer((_) async => [
            LogEntry(
              date: DateTime(2026, 11, 2),
              bonusTime: Duration.zero,
              userEdited: false,
              clockedInTime: DateTime(2026, 11, 2, 7),
              clockedOutTime: DateTime(2026, 11, 2, 15),
              onlineWork: false,
            ),
          ]);

      Future<List<String>> catsShown({required bool light}) async {
        await tester.pumpWidget(MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<SettingsBloc>.value(value: settings),
            BlocProvider(
              create: (_) => CalendarBloc(
                getLogs: getLogs,
                getStartingBalance: zeroStartingBalance(),
                repository: _MockLogRepository(),
                today: DateTime(2026, 11, 2),
              )..add(const CalendarStarted()),
            ),
          ],
          child: MaterialApp(
            home: ScreenTheme(light: light, child: const CalendarScreen()),
          ),
        ));
        await tester.pump();
        await tester.pump();
        return [
          for (final svg in tester.widgetList<SvgPicture>(find.byType(SvgPicture)))
            if (svg.bytesLoader case SvgAssetLoader(:final assetName))
              if (assetName.startsWith('assets/cats/')) assetName,
        ];
      }

      final light = await catsShown(light: true);
      expect(light, isNotEmpty);
      expect(light.every((a) => !a.contains('_dark')), isTrue, reason: '$light');

      final dark = await catsShown(light: false);
      expect(dark, isNotEmpty);
      expect(dark.every((a) => a.contains('_dark')), isTrue, reason: '$dark');
    });
  });
}
