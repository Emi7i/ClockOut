import 'package:bloc_test/bloc_test.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/calendar/bloc/calendar_bloc.dart';
import 'package:clock_app/features/calendar/cat_assets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/memory_bank_repository.dart';

class MockGetLogsUseCase extends Mock implements GetLogsUseCase {}

class MockLogRepository extends Mock implements LogRepository {}

class FakeLogEntry extends Fake implements LogEntry {}

void main() {
  late MockGetLogsUseCase getLogs;
  late MockLogRepository repository;
  final today = DateTime(2026, 11, 23, 9, 30);

  LogEntry log(DateTime date, int bonusMinutes, {int? id}) => LogEntry(
        id: id,
        date: date,
        bonusTime: Duration(minutes: bonusMinutes),
        userEdited: false,
        onlineWork: false,
      );

  setUpAll(() => registerFallbackValue(FakeLogEntry()));

  setUp(() {
    getLogs = MockGetLogsUseCase();
    repository = MockLogRepository();
  });

  CalendarBloc build() => CalendarBloc(
        getLogs: getLogs,
        getStartingBalance: zeroStartingBalance(),
        repository: repository,
        today: today,
      );

  test('starts on the current month with today selected', () {
    final state = build().state;
    expect(state.visibleMonth, DateTime(2026, 11));
    expect(state.selectedDay, DateTime(2026, 11, 23));
  });

  blocTest<CalendarBloc, CalendarState>(
    'indexes logs by day and picks a cat for each',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 20, 15), 30),
          log(DateTime(2026, 11, 21, 8), -10),
          log(DateTime(2026, 11, 22, 17), 0),
        ]),
    build: build,
    act: (bloc) => bloc.add(const CalendarStarted()),
    verify: (bloc) {
      final s = bloc.state;
      expect(s.isLoading, isFalse);
      expect(s.logOn(DateTime(2026, 11, 20)), isNotNull);
      expect(s.catOn(DateTime(2026, 11, 20)), CatAssets.bonusTime);
      expect(s.catOn(DateTime(2026, 11, 21)), CatAssets.earlyLeave);
      expect(s.catOn(DateTime(2026, 11, 22)), CatAssets.worker);
      expect(s.catOn(DateTime(2026, 11, 19)), isNull);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'bank balance adds bonus, subtracts early leaves and bank vacations',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 20, 15), 120),
          log(DateTime(2026, 11, 21, 8), -30),
          LogEntry.manual(
            type: LogType.vacation,
            day: DateTime(2026, 11, 22),
            shiftDuration: const Duration(hours: 8),
            useBank: true,
          ),
        ]),
    build: build,
    act: (bloc) => bloc.add(const CalendarStarted()),
    verify: (bloc) => expect(
      bloc.state.bankBalance,
      const Duration(hours: -6, minutes: -30),
    ),
  );

  blocTest<CalendarBloc, CalendarState>(
    'month change normalises to the first of the month',
    build: build,
    act: (bloc) => bloc.add(CalendarMonthChanged(DateTime(2026, 12, 15))),
    verify: (bloc) => expect(bloc.state.visibleMonth, DateTime(2026, 12)),
  );

  blocTest<CalendarBloc, CalendarState>(
    'asking for today shows its month and selects it',
    build: build,
    act: (bloc) {
      bloc.add(CalendarMonthChanged(DateTime(2028, 2)));
      bloc.add(CalendarDaySelected(DateTime(2028, 2, 9)));
      bloc.add(const CalendarTodayRequested());
    },
    verify: (bloc) {
      expect(bloc.state.visibleMonth, DateTime(2026, 11));
      expect(bloc.state.selectedDay, DateTime(2026, 11, 23));
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'day selection strips the time',
    build: build,
    act: (bloc) => bloc.add(CalendarDaySelected(DateTime(2026, 11, 25, 14))),
    verify: (bloc) => expect(bloc.state.selectedDay, DateTime(2026, 11, 25)),
  );

  LogEntry vacationOn(DateTime day, {int? id}) => LogEntry.manual(
        id: id,
        type: LogType.vacation,
        day: day,
        shiftDuration: const Duration(hours: 8),
      );

  blocTest<CalendarBloc, CalendarState>(
    'adding logs stores each one, reloads once, and selects the first day',
    setUp: () {
      when(() => repository.addLog(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => []);
    },
    build: build,
    act: (bloc) => bloc.add(CalendarLogsAdded([
      vacationOn(DateTime(2026, 11, 26)),
      vacationOn(DateTime(2026, 11, 27)),
      vacationOn(DateTime(2026, 11, 28)),
    ])),
    verify: (bloc) {
      final saved = verify(() => repository.addLog(captureAny())).captured;
      expect(saved, hasLength(3));
      expect((saved.first as LogEntry).type, LogType.vacation);
      expect(bloc.state.selectedDay, DateTime(2026, 11, 26));
      verify(() => getLogs()).called(1);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'days that already have a log are skipped (one log per day)',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 27, 9), 0, id: 1),
        ]),
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      when(() => repository.addLog(any())).thenAnswer((_) async {});
      bloc.add(CalendarLogsAdded([
        vacationOn(DateTime(2026, 11, 26)),
        vacationOn(DateTime(2026, 11, 27)), // taken
        vacationOn(DateTime(2026, 11, 28)),
      ]));
    },
    verify: (_) {
      final saved = verify(() => repository.addLog(captureAny())).captured;
      expect(saved.map((e) => (e as LogEntry).date.day), [26, 28]);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'adding onto an occupied day alone does nothing',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 26, 9), 0, id: 1),
        ]),
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      bloc.add(CalendarLogsAdded([vacationOn(DateTime(2026, 11, 26))]));
    },
    verify: (_) => verifyNever(() => repository.addLog(any())),
  );

  blocTest<CalendarBloc, CalendarState>(
    'updating a log saves it (same id), adds extra days, and reloads once',
    setUp: () {
      when(() => repository.updateLog(any())).thenAnswer((_) async {});
      when(() => repository.addLog(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => []);
    },
    build: build,
    act: (bloc) => bloc.add(CalendarLogUpdated(
      vacationOn(DateTime(2026, 11, 20), id: 4),
      additional: [vacationOn(DateTime(2026, 11, 21))],
    )),
    verify: (bloc) {
      final updated = verify(() => repository.updateLog(captureAny())).captured.single
          as LogEntry;
      expect(updated.id, 4);
      expect(updated.userEdited, isTrue);
      verify(() => repository.addLog(any())).called(1);
      verify(() => getLogs()).called(1);
      expect(bloc.state.selectedDay, DateTime(2026, 11, 20));
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'a log cannot be moved onto a day owned by another log',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 26, 9), 0, id: 1),
        ]),
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      bloc.add(CalendarLogUpdated(vacationOn(DateTime(2026, 11, 26), id: 2)));
    },
    verify: (_) => verifyNever(() => repository.updateLog(any())),
  );

  blocTest<CalendarBloc, CalendarState>(
    'a log can be saved on its own day',
    setUp: () {
      when(() => repository.updateLog(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => [
            log(DateTime(2026, 11, 26, 9), 0, id: 1),
          ]);
    },
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      bloc.add(CalendarLogUpdated(vacationOn(DateTime(2026, 11, 26), id: 1)));
    },
    verify: (_) => verify(() => repository.updateLog(any())).called(1),
  );

  blocTest<CalendarBloc, CalendarState>(
    'deleting a log removes it and reloads',
    setUp: () {
      when(() => repository.deleteLog(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => []);
    },
    build: build,
    act: (bloc) =>
        bloc.add(CalendarLogDeleted(log(DateTime(2026, 11, 20), 0, id: 9))),
    verify: (_) {
      verify(() => repository.deleteLog(9)).called(1);
      verify(() => getLogs()).called(1);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'deleting several logs removes them together and reloads once',
    setUp: () {
      when(() => repository.deleteLogs(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => []);
    },
    build: build,
    act: (bloc) => bloc.add(CalendarLogsDeleted([
      log(DateTime(2026, 11, 20, 7), 0, id: 3),
      log(DateTime(2026, 11, 21, 7), 0, id: 4),
      log(DateTime(2026, 11, 22, 7), 0), // not stored yet: no id to delete
    ])),
    verify: (_) {
      verify(() => repository.deleteLogs([3, 4])).called(1);
      verifyNever(() => repository.deleteLog(any()));
      verify(() => getLogs()).called(1);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'deleting nothing does not touch the repository',
    build: build,
    act: (bloc) => bloc.add(const CalendarLogsDeleted([])),
    verify: (_) {
      verifyNever(() => repository.deleteLogs(any()));
      verifyNever(() => getLogs());
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'restoring puts the logs back with their ids and reloads once',
    setUp: () {
      when(() => repository.addLog(any())).thenAnswer((_) async {});
      when(() => getLogs()).thenAnswer((_) async => []);
    },
    build: build,
    act: (bloc) => bloc.add(CalendarLogsRestored([
      log(DateTime(2026, 11, 20, 7), 30, id: 3),
      log(DateTime(2026, 11, 21, 7), 0, id: 4),
    ])),
    verify: (bloc) {
      final saved =
          verify(() => repository.addLog(captureAny())).captured.cast<LogEntry>();
      expect(saved.map((l) => l.id), [3, 4]);
      expect(saved.first.bonusTime, const Duration(minutes: 30));
      verify(() => getLogs()).called(1);
      // Restoring is not a selection change.
      expect(bloc.state.selectedDay, DateTime(2026, 11, 23));
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'restoring skips a day that has a log again (one log per day)',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 20, 9), 0, id: 9),
        ]),
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      when(() => repository.addLog(any())).thenAnswer((_) async {});
      bloc.add(CalendarLogsRestored([
        log(DateTime(2026, 11, 20, 7), 0, id: 3), // taken since the delete
        log(DateTime(2026, 11, 21, 7), 0, id: 4),
      ]));
    },
    verify: (_) {
      final saved =
          verify(() => repository.addLog(captureAny())).captured.cast<LogEntry>();
      expect(saved.map((l) => l.id), [4]);
    },
  );

  blocTest<CalendarBloc, CalendarState>(
    'restoring when every day is taken changes nothing',
    setUp: () => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 20, 9), 0, id: 9),
        ]),
    build: build,
    act: (bloc) async {
      bloc.add(const CalendarStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);
      bloc.add(CalendarLogsRestored([log(DateTime(2026, 11, 20, 7), 0, id: 3)]));
    },
    verify: (_) {
      verifyNever(() => repository.addLog(any()));
      verify(() => getLogs()).called(1); // only the initial load
    },
  );

  group('logs between two days', () {
    Future<CalendarState> loaded(CalendarBloc bloc) async {
      bloc.add(const CalendarStarted());
      return bloc.stream.firstWhere((s) => !s.isLoading);
    }

    setUp(() => when(() => getLogs()).thenAnswer((_) async => [
          log(DateTime(2026, 11, 3, 7), 0, id: 1),
          log(DateTime(2026, 11, 5, 7), 0, id: 2),
          log(DateTime(2026, 11, 10, 15, 30), 0, id: 3), // logged mid-afternoon
          log(DateTime(2026, 11, 11, 7), 0, id: 4),
        ]));

    test('include both end days whatever time of day they were logged',
        () async {
      final state = await loaded(build());

      final ids = state
          .logsBetween(DateTime(2026, 11, 3), DateTime(2026, 11, 10))
          .map((l) => l.id);
      expect(ids, [1, 2, 3]);
    });

    test('skip days without a log and come back oldest first', () async {
      final state = await loaded(build());

      final ids = state
          .logsBetween(DateTime(2026, 11, 4), DateTime(2026, 11, 9))
          .map((l) => l.id);
      expect(ids, [2]);
    });

    test('are empty when nothing was logged in the range', () async {
      final state = await loaded(build());

      expect(state.logsBetween(DateTime(2026, 12), DateTime(2026, 12, 31)),
          isEmpty);
    });

    test('a single day range finds that day', () async {
      final state = await loaded(build());

      final logs =
          state.logsBetween(DateTime(2026, 11, 10), DateTime(2026, 11, 10));
      expect(logs.map((l) => l.id), [3]);
    });
  });

  group('the bank starts from the starting balance', () {
    test('bank = starting balance + every log', () async {
      when(() => getLogs()).thenAnswer((_) async => [
            log(DateTime(2026, 11, 20, 15), 120, id: 1),
            log(DateTime(2026, 11, 21, 15), -30, id: 2),
          ]);
      final bloc = CalendarBloc(
        getLogs: getLogs,
        getStartingBalance: GetStartingBalanceUseCase(
            MemoryBankRepository(const Duration(hours: 10))),
        repository: repository,
        today: today,
      );
      addTearDown(bloc.close);

      bloc.add(const CalendarStarted());
      final loaded = await bloc.stream.firstWhere((s) => !s.isLoading);

      expect(loaded.startingBalance, const Duration(hours: 10));
      expect(loaded.bankBalance, const Duration(hours: 11, minutes: 30));
    });

    test('with no logs the bank is just the starting balance', () async {
      when(() => getLogs()).thenAnswer((_) async => []);
      final bloc = CalendarBloc(
        getLogs: getLogs,
        getStartingBalance: GetStartingBalanceUseCase(
            MemoryBankRepository(const Duration(minutes: -45))),
        repository: repository,
        today: today,
      );
      addTearDown(bloc.close);

      bloc.add(const CalendarStarted());
      final loaded = await bloc.stream.firstWhere((s) => !s.isLoading);

      expect(loaded.bankBalance, const Duration(minutes: -45));
    });
  });
}
