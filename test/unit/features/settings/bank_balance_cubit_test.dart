import 'package:clock_app/domain/repositories/bank_repository.dart';
import 'package:clock_app/domain/use_cases/adjust_bank_use_case.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/settings/bloc/bank_balance_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/memory_bank_repository.dart';
import '../../../helpers/memory_log_repository.dart';

/// A bank whose write fails, to see what the cubit shows afterwards.
class _FailingBank extends MemoryBankRepository implements BankRepository {
  _FailingBank(super.start);

  @override
  Future<void> setStartingBalance(Duration balance) =>
      throw StateError('disk full');
}

void main() {
  late MemoryLogRepository logs;
  late MemoryBankRepository bank;

  BankBalanceCubit build({
    Duration start = Duration.zero,
    Duration logBonus = Duration.zero,
    bool failingBank = false,
  }) {
    logs = MemoryLogRepository([
      if (logBonus != Duration.zero) dayWithBonus(logBonus),
    ]);
    bank = failingBank ? _FailingBank(start) : MemoryBankRepository(start);
    return BankBalanceCubit(
      getLogs: GetLogsUseCase(logs),
      getStartingBalance: GetStartingBalanceUseCase(bank),
      adjustBank: AdjustBankUseCase(logs, bank),
    );
  }

  test('it knows nothing until it has read the bank', () {
    final cubit = build();
    expect(cubit.state.balance, isNull);
  });

  test('load: the balance is the starting balance plus every log\'s bonus',
      () async {
    final cubit = build(
      start: const Duration(hours: 2),
      logBonus: const Duration(hours: 1, minutes: 30),
    );

    await cubit.load();

    expect(cubit.state.balance, const Duration(hours: 3, minutes: 30));
  });

  test('adjustTo: the bank becomes the wanted balance and the state follows',
      () async {
    final cubit = build(logBonus: const Duration(hours: 3));
    await cubit.load();

    await cubit.adjustTo(const Duration(hours: 10));

    expect(cubit.state.balance, const Duration(hours: 10));
    // Only the starting balance moved; the log is untouched.
    expect(bank.start, const Duration(hours: 7));
    expect(logs.logs.single.bonusTime, const Duration(hours: 3));
  });

  test('adjustTo can overdraw the bank', () async {
    final cubit = build(logBonus: const Duration(hours: 3));
    await cubit.load();

    await cubit.adjustTo(const Duration(hours: -2));

    expect(cubit.state.balance, const Duration(hours: -2));
  });

  test('adjustTo the balance it already has writes nothing', () async {
    final cubit = build(
      start: const Duration(hours: 1),
      logBonus: const Duration(hours: 2),
    );
    await cubit.load();

    await cubit.adjustTo(const Duration(hours: 3));

    expect(bank.start, const Duration(hours: 1));
    expect(cubit.state.balance, const Duration(hours: 3));
  });

  test('a failed write throws, and the state shows the real balance',
      () async {
    final cubit = build(
      start: const Duration(hours: 1),
      failingBank: true,
    );
    await cubit.load();

    await expectLater(
      cubit.adjustTo(const Duration(hours: 9)),
      throwsA(isA<StateError>()),
    );

    expect(cubit.state.balance, const Duration(hours: 1));
    expect(bank.start, const Duration(hours: 1));
  });
}
