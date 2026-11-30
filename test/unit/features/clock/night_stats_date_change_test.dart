import 'dart:async';

import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/memory_bank_repository.dart';
import '../../../helpers/memory_log_repository.dart';
import '../../../helpers/memory_settings_repository.dart';

/// The Night stats watch the date: when it changes they recalculate by
/// themselves. These tests run on the widget-test clock, so a "midnight" costs
/// nothing; the cubit is closed WITHOUT awaiting (inside fake time a close
/// future never completes) after cancelling its timer.
void main() {
  LogEntry vacationOn(DateTime day) => LogEntry.manual(
        type: LogType.vacation,
        day: day,
        shiftDuration: const Duration(hours: 8),
      );

  LogEntry remoteOn(DateTime day) => LogEntry.manual(
        type: LogType.remote,
        day: day,
        shiftDuration: const Duration(hours: 8),
      );

  NightStatsCubit build(List<LogEntry> logs, DateTime Function() now) =>
      NightStatsCubit(
        getLogs: GetLogsUseCase(MemoryLogRepository(logs)),
        getStartingBalance: GetStartingBalanceUseCase(MemoryBankRepository()),
        getAnnualVacationDays: defaultAnnualVacationDays(),
        now: now,
      );

  testWidgets('the year turns by itself at midnight: 22 days again',
      (tester) async {
    var clock = DateTime(2026, 12, 31, 23, 59);
    final cubit = build([
      vacationOn(DateTime(2026, 12, 30)),
      vacationOn(DateTime(2026, 12, 31)),
    ], () => clock);
    await cubit.refresh();
    expect(cubit.state.vacation.daysLeft, 20);

    // Midnight passes: the cubit recalculates without anyone asking.
    clock = DateTime(2027, 1, 1, 0, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await tester.pump();

    expect(cubit.state.vacation.daysAvailable, 22);
    expect(cubit.state.vacation.daysLeft, 22);
    expect(cubit.state.vacation.progress, 0);
    unawaited(cubit.close());
  });

  testWidgets('the week turns by itself: Saturday night to Sunday gives the '
      'remote day back', (tester) async {
    var clock = DateTime(2026, 11, 28, 23, 58); // a Saturday
    final cubit = build([remoteOn(DateTime(2026, 11, 24))], () => clock);
    await cubit.refresh();
    expect(cubit.state.remote.available, isFalse);

    clock = DateTime(2026, 11, 29, 0, 0, 1); // Sunday
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();

    expect(cubit.state.remote.available, isTrue);
    unawaited(cubit.close());
  });

  testWidgets('it keeps watching: the next midnight is handled too',
      (tester) async {
    var clock = DateTime(2026, 11, 28, 12); // Saturday noon
    final cubit = build([remoteOn(DateTime(2026, 11, 30))], () => clock);
    await cubit.refresh();
    expect(cubit.state.remote.available, isTrue); // the log is next week

    clock = DateTime(2026, 11, 29, 0, 0, 1); // Sunday: still before Monday
    await tester.pump(const Duration(hours: 13));
    await tester.pump();
    expect(cubit.state.remote.available, isFalse); // week of Nov 29 holds it

    clock = DateTime(2026, 12, 6, 0, 0, 1); // the Sunday after
    await tester.pump(const Duration(days: 7));
    await tester.pump();
    expect(cubit.state.remote.available, isTrue);
    unawaited(cubit.close());
  });

  testWidgets('a closed cubit stops watching the date', (tester) async {
    final cubit = build(const [], () => DateTime(2026, 6, 1, 12));
    await cubit.refresh();
    unawaited(cubit.close());
    // No timer is left to fire (a pending one would fail this test).
    await tester.pump(const Duration(days: 2));
  });
}
