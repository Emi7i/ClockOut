import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/app_shell.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/logs/bloc/logs_bloc.dart';
import 'package:clock_app/features/settings/bloc/settings_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/memory_bank_repository.dart';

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

  testWidgets(
      'closing the calendar recalculates the Night stats (a remote day added '
      'there must move the comet at once)', (tester) async {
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

    final clockBloc = _MockClockBloc();
    final settingsBloc = _MockSettingsBloc();
    final logsBloc = _MockLogsBloc();
    final nightStats = _MockNightStats();
    final getLogs = _MockGetLogs();
    when(() => clockBloc.state)
        .thenReturn(ClockIdle(currentTime: DateTime(2026, 11, 24, 9)));
    when(() => clockBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => settingsBloc.state).thenReturn(const SettingsLoaded(
      accentColor: Color(0xFF3685DF),
      is12HourFormat: true,
      alarmDelayMinutes: 15,
    ));
    when(() => logsBloc.state).thenReturn(const LogsLoading());
    when(() => nightStats.state).thenReturn(NightStatsState());
    when(() => nightStats.refresh()).thenAnswer((_) async {});
    when(() => getLogs()).thenAnswer((_) async => []);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        RepositoryProvider<GetLogsUseCase>.value(value: getLogs),
        RepositoryProvider<GetStartingBalanceUseCase>.value(
            value: zeroStartingBalance()),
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

    // Open the calendar, then close it again.
    await tester.tap(find.bySemanticsLabel('Calendar'));
    await tester.pump(const Duration(milliseconds: 500));
    verifyNever(() => nightStats.refresh()); // nothing changed yet

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => nightStats.refresh()).called(1);
  });
}
