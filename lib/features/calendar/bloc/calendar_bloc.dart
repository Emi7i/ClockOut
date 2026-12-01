import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/utils/month_grid.dart';
import '../../../domain/entities/log_entry.dart';
import '../../../domain/repositories/log_repository.dart';
import '../../../domain/use_cases/get_logs_use_case.dart';
import '../../../domain/use_cases/get_starting_balance_use_case.dart';
import '../cat_assets.dart';

part 'calendar_event.dart';
part 'calendar_state.dart';

class CalendarBloc extends Bloc<CalendarEvent, CalendarState> {
  final GetLogsUseCase _getLogs;
  final GetStartingBalanceUseCase _getStartingBalance;
  final LogRepository _repository;

  CalendarBloc({
    required GetLogsUseCase getLogs,
    required GetStartingBalanceUseCase getStartingBalance,
    required LogRepository repository,
    DateTime? today,
  })  : _getLogs = getLogs,
        _getStartingBalance = getStartingBalance,
        _repository = repository,
        super(_initialState(today ?? DateTime.now())) {
    on<CalendarStarted>(_onStarted);
    on<CalendarMonthChanged>(_onMonthChanged);
    on<CalendarTodayRequested>(_onTodayRequested);
    on<CalendarDaySelected>(_onDaySelected);
    on<CalendarLogsAdded>(_onLogsAdded);
    on<CalendarLogUpdated>(_onLogUpdated);
    on<CalendarLogDeleted>(_onLogDeleted);
    on<CalendarLogsDeleted>(_onLogsDeleted);
    on<CalendarLogsRestored>(_onLogsRestored);
  }

  static CalendarState _initialState(DateTime now) => CalendarState(
        visibleMonth: DateTime(now.year, now.month),
        selectedDay: MonthGrid.dateOnly(now),
        today: MonthGrid.dateOnly(now),
      );

  Future<void> _onStarted(
    CalendarStarted _,
    Emitter<CalendarState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    await _reload(emit);
  }

  void _onMonthChanged(
    CalendarMonthChanged event,
    Emitter<CalendarState> emit,
  ) {
    emit(state.copyWith(
      visibleMonth: DateTime(event.month.year, event.month.month),
    ));
  }

  void _onTodayRequested(
    CalendarTodayRequested _,
    Emitter<CalendarState> emit,
  ) {
    emit(state.copyWith(
      visibleMonth: DateTime(state.today.year, state.today.month),
      selectedDay: state.today,
    ));
  }

  void _onDaySelected(
    CalendarDaySelected event,
    Emitter<CalendarState> emit,
  ) {
    emit(state.copyWith(selectedDay: MonthGrid.dateOnly(event.day)));
  }

  Future<void> _onLogsAdded(
    CalendarLogsAdded event,
    Emitter<CalendarState> emit,
  ) async {
    final added = await _addToFreeDays(event.entries);
    if (added.isEmpty) return;

    await _reload(emit);
    emit(state.copyWith(selectedDay: MonthGrid.dateOnly(added.first.date)));
  }

  /// Returns the entries that were stored; days that already have a log are
  /// skipped.
  Future<List<LogEntry>> _addToFreeDays(List<LogEntry> entries) async {
    final added = <LogEntry>[];
    for (final entry in entries) {
      final day = MonthGrid.dateOnly(entry.date);
      final taken = state.logOn(day) != null ||
          added.any(
            (a) => MonthGrid.isSameDay(a.date, day),
          );
      if (taken) continue;
      await _repository.addLog(entry);
      added.add(entry);
    }
    return added;
  }

  Future<void> _onLogUpdated(
    CalendarLogUpdated event,
    Emitter<CalendarState> emit,
  ) async {
    // Moving a log onto a day that belongs to another log is not allowed.
    final occupant = state.logOn(event.entry.date);
    if (occupant != null && occupant.id != event.entry.id) return;

    await _repository.updateLog(event.entry);
    await _addToFreeDays(event.additional);
    await _reload(emit);
    emit(state.copyWith(selectedDay: MonthGrid.dateOnly(event.entry.date)));
  }

  Future<void> _onLogDeleted(
    CalendarLogDeleted event,
    Emitter<CalendarState> emit,
  ) async {
    final id = event.entry.id;
    if (id == null) return;
    await _repository.deleteLog(id);
    await _reload(emit);
  }

  Future<void> _onLogsDeleted(
    CalendarLogsDeleted event,
    Emitter<CalendarState> emit,
  ) async {
    final ids = [
      for (final entry in event.entries)
        if (entry.id != null) entry.id!,
    ];
    if (ids.isEmpty) return;
    await _repository.deleteLogs(ids);
    await _reload(emit);
  }

  /// Days that got a new log since the delete keep it (one log per day).
  Future<void> _onLogsRestored(
    CalendarLogsRestored event,
    Emitter<CalendarState> emit,
  ) async {
    final restored = await _addToFreeDays(event.entries);
    if (restored.isEmpty) return;
    await _reload(emit);
  }

  Future<void> _reload(Emitter<CalendarState> emit) async {
    final entries = await _getLogs();
    emit(state.copyWith(
      logByDay: _indexByDay(entries),
      startingBalance: await _getStartingBalance(),
      isLoading: false,
    ));
  }

  static Map<DateTime, LogEntry> _indexByDay(List<LogEntry> entries) => {
        for (final entry in entries) MonthGrid.dateOnly(entry.date): entry,
      };
}
