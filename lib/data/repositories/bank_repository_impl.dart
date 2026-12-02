import '../../domain/repositories/bank_repository.dart';
import '../datasources/database_manager.dart';

class BankRepositoryImpl implements BankRepository {
  final DatabaseManager _dbManager;

  BankRepositoryImpl(this._dbManager);

  @override
  Future<Duration> getStartingBalance() async =>
      Duration(minutes: await _dbManager.getStartingBalanceMinutes());

  @override
  Future<void> setStartingBalance(Duration balance) =>
      _dbManager.setStartingBalanceMinutes(balance.inMinutes);
}
