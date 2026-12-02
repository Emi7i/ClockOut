import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/stats/ledger_stats.dart';
import '../../../domain/use_cases/adjust_bank_use_case.dart';
import '../../../domain/use_cases/get_logs_use_case.dart';
import '../../../domain/use_cases/get_starting_balance_use_case.dart';

class BankBalanceState {
  final Duration? balance;
  const BankBalanceState([this.balance]);

  @override
  bool operator ==(Object other) =>
      other is BankBalanceState && other.balance == balance;

  @override
  int get hashCode => balance.hashCode;
}

class BankBalanceCubit extends Cubit<BankBalanceState> {
  final GetLogsUseCase _getLogs;
  final GetStartingBalanceUseCase _getStartingBalance;
  final AdjustBankUseCase _adjustBank;

  BankBalanceCubit({
    required GetLogsUseCase getLogs,
    required GetStartingBalanceUseCase getStartingBalance,
    required AdjustBankUseCase adjustBank,
  })  : _getLogs = getLogs,
        _getStartingBalance = getStartingBalance,
        _adjustBank = adjustBank,
        super(const BankBalanceState());

  Future<void> load() async {
    final logs = await _getLogs();
    final start = await _getStartingBalance();
    if (isClosed) return;
    emit(BankBalanceState(bankBalance(logs, startingBalance: start)));
  }

  /// The balance is read again afterwards even if the write failed, so it is
  /// always the real one.
  Future<void> adjustTo(Duration wanted) async {
    try {
      await _adjustBank(wanted);
    } finally {
      await load();
    }
  }
}
