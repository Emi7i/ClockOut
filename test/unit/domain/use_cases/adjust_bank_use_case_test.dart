import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/stats/ledger_stats.dart';
import 'package:clock_app/domain/use_cases/adjust_bank_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/memory_bank_repository.dart';
import '../../../helpers/memory_log_repository.dart';

void main() {
  late MemoryLogRepository logs;
  late MemoryBankRepository bank;
  late AdjustBankUseCase adjust;

  void build(List<LogEntry> initial, {Duration start = Duration.zero}) {
    logs = MemoryLogRepository(initial);
    bank = MemoryBankRepository(start);
    adjust = AdjustBankUseCase(logs, bank);
  }

  Duration current() => bankBalance(logs.logs, startingBalance: bank.start);

  test('raising the bank adds the difference to the starting balance',
      () async {
    build([dayWithBonus(const Duration(hours: 3))]);

    final change = await adjust(const Duration(hours: 10));

    expect(change, const Duration(hours: 7));
    expect(bank.start, const Duration(hours: 7));
    expect(current(), const Duration(hours: 10));
  });

  test('lowering the bank subtracts the difference', () async {
    build([dayWithBonus(const Duration(hours: 3))],
        start: const Duration(hours: 2));

    final change = await adjust(const Duration(hours: 1));

    expect(change, const Duration(hours: -4)); // 5 h -> 1 h
    expect(bank.start, const Duration(hours: -2));
    expect(current(), const Duration(hours: 1));
  });

  test('the bank can be set below zero', () async {
    build([dayWithBonus(const Duration(hours: 1))]);
    await adjust(const Duration(hours: -3));
    expect(current(), const Duration(hours: -3));
    expect(bank.start, const Duration(hours: -4));
  });

  test('the logs are never touched', () async {
    build([
      dayWithBonus(const Duration(hours: 3), id: 1),
      dayWithBonus(const Duration(minutes: -30),
          date: DateTime(2026, 11, 21), id: 2),
    ]);
    await adjust(const Duration(hours: 20));
    expect(logs.logs, hasLength(2));
    expect(logs.logs.map((l) => l.bonusTime),
        [const Duration(hours: 3), const Duration(minutes: -30)]);
  });

  test('asking for the balance it already is changes nothing', () async {
    build([dayWithBonus(const Duration(hours: 3))],
        start: const Duration(hours: 1));

    final change = await adjust(const Duration(hours: 4));

    expect(change, Duration.zero);
    expect(bank.start, const Duration(hours: 1));
  });

  test('adjusting twice lands on the last value, not the sum', () async {
    build([dayWithBonus(const Duration(hours: 3))]);
    await adjust(const Duration(hours: 10));
    await adjust(const Duration(hours: 6));
    expect(current(), const Duration(hours: 6));
    expect(bank.start, const Duration(hours: 3));
  });

  test('it stays exact after the logs change later', () async {
    build([dayWithBonus(const Duration(hours: 3))]);
    await adjust(const Duration(hours: 10)); // starting balance 7 h

    // A shift ends early (-5 h) and another one earns 1 h.
    logs.logs.add(dayWithBonus(const Duration(hours: -5),
        date: DateTime(2026, 11, 21)));
    logs.logs.add(dayWithBonus(const Duration(hours: 1),
        date: DateTime(2026, 11, 22)));
    expect(current(), const Duration(hours: 6)); // the start did not move

    await adjust(const Duration(hours: 6)); // already right
    expect(bank.start, const Duration(hours: 7));
    await adjust(const Duration(hours: 8));
    expect(current(), const Duration(hours: 8));
  });

  test('an empty history works too', () async {
    build(const []);
    await adjust(const Duration(hours: 12, minutes: 30));
    expect(current(), const Duration(hours: 12, minutes: 30));
  });
}
