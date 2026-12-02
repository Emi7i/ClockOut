import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/use_cases/get_day_allowances_use_case.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/memory_bank_repository.dart';
import '../../../helpers/memory_log_repository.dart';
import '../../../helpers/memory_settings_repository.dart';

void main() {
  late MemoryLogRepository repo;
  var bank = MemoryBankRepository();
  var settings = MemorySettingsRepository();
  late NightStatsCubit cubit;

  NightStatsCubit build(List<LogEntry> logs,
      {Duration start = Duration.zero,
      int annualDays = 22,
      int remoteDays = 1,
      DateTime Function()? now}) {
    bank = MemoryBankRepository(start);
    settings = MemorySettingsRepository(
        annualVacationDays: annualDays, remoteDaysPerWeek: remoteDays);
    repo = MemoryLogRepository(logs);
    return cubit = NightStatsCubit(
      getLogs: GetLogsUseCase(repo),
      getStartingBalance: GetStartingBalanceUseCase(bank),
      getDayAllowances: GetDayAllowancesUseCase(settings),
      now: now,
    );
  }

  tearDown(() => cubit.close());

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

  test('starts empty: a fresh bank, 22 vacation days, the remote day free',
      () {
    build(const []);
    expect(cubit.state.bank, Duration.zero);
    expect(cubit.state.vacation.daysLeft, 22);
    expect(cubit.state.remote.available, isTrue);
  });

  test('vacation and remote are calculated from the logs for "now"', () async {
    build([
      vacationOn(DateTime(2026, 3, 2)),
      vacationOn(DateTime(2026, 3, 3)),
      vacationOn(DateTime(2025, 3, 3)), // last year: no longer counts
      remoteOn(DateTime(2026, 11, 24)),
    ], now: () => DateTime(2026, 11, 25, 9));
    await cubit.refresh();

    expect(cubit.state.vacation.daysAvailable, 22);
    expect(cubit.state.vacation.daysLeft, 20);
    expect(cubit.state.remote.available, isFalse);
  });

  test('the yearly vacation allowance comes from the setting', () async {
    build([
      vacationOn(DateTime(2026, 3, 2)),
      vacationOn(DateTime(2026, 3, 3)),
    ], annualDays: 30, now: () => DateTime(2026, 11, 25, 9));
    await cubit.refresh();

    expect(cubit.state.vacation.daysAvailable, 30);
    expect(cubit.state.vacation.daysLeft, 28);
  });

  test('the weekly remote days come from the setting', () async {
    // Tuesday 2026-11-24: two remote days logged this week.
    build([
      remoteOn(DateTime(2026, 11, 23)),
      remoteOn(DateTime(2026, 11, 24)),
    ], remoteDays: 3, now: () => DateTime(2026, 11, 24, 9));
    await cubit.refresh();

    expect(cubit.state.remote.daysAvailable, 3);
    expect(cubit.state.remote.daysLeft, 1);
    expect(cubit.state.remote.available, isTrue);
  });

  test('no remote days at all: nothing left, the comet at the end', () async {
    build(const [], remoteDays: 0, now: () => DateTime(2026, 11, 24, 9));
    await cubit.refresh();

    expect(cubit.state.remote.daysAvailable, 0);
    expect(cubit.state.remote.available, isFalse);
    expect(cubit.state.remote.progress, 1);
  });

  test('a changed setting shows on the next refresh', () async {
    build(const [], now: () => DateTime(2026, 11, 25, 9));
    await cubit.refresh();
    expect(cubit.state.vacation.daysAvailable, 22);

    // (The settings repository is the one build() made for this cubit.)
    settings.settings = settings.settings
        .copyWith(annualVacationDays: 25, remoteDaysPerWeek: 4);
    await cubit.refresh();
    expect(cubit.state.vacation.daysAvailable, 25);
    expect(cubit.state.vacation.daysLeft, 25);
    expect(cubit.state.remote.daysAvailable, 4);
  });

  test('the date is read from the clock given, not the real one', () async {
    build([vacationOn(DateTime(2031, 5, 5))], now: () => DateTime(2031, 6, 1));
    await cubit.refresh();
    expect(cubit.state.vacation.daysLeft, 21);
  });

  test('refresh reads the bank as the sum of every log', () async {
    build([
      dayWithBonus(const Duration(hours: 2)),
      dayWithBonus(const Duration(minutes: -30), date: DateTime(2026, 11, 21)),
    ]);
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(minutes: 90));
  });

  test('the bank is the starting balance plus the logs', () async {
    build([dayWithBonus(const Duration(hours: 2))],
        start: const Duration(hours: 10));
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(hours: 12));
  });

  test('a changed starting balance shows up on the next refresh', () async {
    build([dayWithBonus(const Duration(hours: 2))]);
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(hours: 2));

    bank.start = const Duration(hours: -5);
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(hours: -3));
  });

  test('refresh picks up a log written since (a shift that just ended)',
      () async {
    build([dayWithBonus(const Duration(hours: 1))]);
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(hours: 1));

    // Ended early: -5 h.
    repo.logs.add(dayWithBonus(const Duration(hours: -5),
        date: DateTime(2026, 11, 21)));
    await cubit.refresh();
    expect(cubit.state.bank, const Duration(hours: -4));
  });

  test('a refresh that finishes after the cubit is closed does nothing',
      () async {
    build([dayWithBonus(const Duration(hours: 1))]);
    final pending = cubit.refresh();
    await cubit.close();
    await pending; // must not throw (no emit on a closed cubit)
  });
}
