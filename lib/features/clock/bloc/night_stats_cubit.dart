import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/stats/ledger_stats.dart';
import '../../../domain/tracks/remote_track.dart';
import '../../../domain/tracks/vacation_track.dart';
import '../../../domain/use_cases/get_day_allowances_use_case.dart';
import '../../../domain/use_cases/get_logs_use_case.dart';
import '../../../domain/use_cases/get_starting_balance_use_case.dart';

/// The real numbers behind the Night screen, all calculated from the logs.
class NightStatsState {
  /// The time bank: the starting balance plus every log's bonus. Can be
  /// negative.
  final Duration bank;

  /// Vacation days of the current year (the yearly allowance from Settings
  /// minus the days taken).
  final VacationStatus vacation;

  /// The remote days of the current week (Sunday to Saturday): the weekly
  /// allowance from Settings minus the days taken.
  final RemoteStatus remote;

  NightStatsState({
    this.bank = Duration.zero,
    VacationStatus? vacation,
    RemoteStatus? remote,
  })  : vacation = vacation ?? vacationStatus(takenDays: 0),
        remote = remote ?? RemoteStatus.fromTaken(takenDays: 0);
}

/// Calculates the Night stats from the logs. Nothing is stored: [refresh]
/// reads the logs and works everything out for "now", so the year and the week
/// roll over by themselves.
///
/// It refreshes itself when the date changes (a timer set for the next
/// midnight). Call [refresh] whenever the logs may have changed (a shift
/// ended, the Night screen is about to show) and when the app comes back to
/// the foreground (the timer may have been missed while it slept).
class NightStatsCubit extends Cubit<NightStatsState> {
  final GetLogsUseCase _getLogs;
  final GetStartingBalanceUseCase _getStartingBalance;
  final GetDayAllowancesUseCase _getDayAllowances;
  final DateTime Function() _now;
  Timer? _dayChange;

  /// [now] is the clock; tests pass their own so dates are under control.
  NightStatsCubit({
    required GetLogsUseCase getLogs,
    required GetStartingBalanceUseCase getStartingBalance,
    required GetDayAllowancesUseCase getDayAllowances,
    DateTime Function()? now,
  })  : _getLogs = getLogs,
        _getStartingBalance = getStartingBalance,
        _getDayAllowances = getDayAllowances,
        _now = now ?? DateTime.now,
        super(NightStatsState());

  Future<void> refresh() async {
    final logs = await _getLogs();
    final start = await _getStartingBalance();
    final allowances = await _getDayAllowances();
    if (isClosed) return;
    final now = _now();
    emit(NightStatsState(
      bank: bankBalance(logs, startingBalance: start),
      vacation: vacationStatusOf(logs,
          now: now, annualDays: allowances.vacationDaysPerYear),
      remote: remoteStatusOf(logs,
          now: now, weeklyDays: allowances.remoteDaysPerWeek),
    ));
    _watchForNextDay(now);
  }

  /// Refreshes again at the next midnight, when the week or the year may turn.
  void _watchForNextDay(DateTime now) {
    _dayChange?.cancel();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _dayChange = Timer(nextMidnight.difference(now), refresh);
  }

  @override
  Future<void> close() {
    _dayChange?.cancel();
    return super.close();
  }
}
