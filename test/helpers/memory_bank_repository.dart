import 'package:clock_app/domain/repositories/bank_repository.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';

/// The bank's starting balance, in memory: a stand-in for the database.
class MemoryBankRepository implements BankRepository {
  Duration start;
  MemoryBankRepository([this.start = Duration.zero]);

  @override
  Future<Duration> getStartingBalance() async => start;

  @override
  Future<void> setStartingBalance(Duration balance) async => start = balance;
}

/// A [GetStartingBalanceUseCase] over a bank that starts at zero.
GetStartingBalanceUseCase zeroStartingBalance() =>
    GetStartingBalanceUseCase(MemoryBankRepository());
