part of 'logs_bloc.dart';

sealed class LogsEvent {
  const LogsEvent();
}

final class LogsStarted extends LogsEvent {
  const LogsStarted();
}

final class LogsDeleteAllRequested extends LogsEvent {
  const LogsDeleteAllRequested();
}

final class LogsPeriodToggled extends LogsEvent {
  const LogsPeriodToggled();
}
