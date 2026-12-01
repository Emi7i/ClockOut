import 'package:material_ui/material_ui.dart';
import '../../../domain/entities/log_entry.dart';
import '../bloc/calendar_bloc.dart';

/// Call right after dispatching the delete. Takes the messenger and bloc up
/// front so it still works when the caller's widget is gone a moment later
/// (the edit popup closes right after deleting).
void showUndoDelete({
  required ScaffoldMessengerState messenger,
  required CalendarBloc bloc,
  required List<LogEntry> logs,
}) {
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(
        logs.length == 1 ? 'Log deleted' : '${logs.length} logs deleted',
      ),
      action: SnackBarAction(
        label: 'Undo',
        // The calendar may have been left by the time Undo is tapped.
        onPressed: () {
          if (!bloc.isClosed) bloc.add(CalendarLogsRestored(logs));
        },
      ),
    ));
}
