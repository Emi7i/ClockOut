import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/month_grid.dart';
import '../bloc/calendar_bloc.dart';
import '../widgets/add_log_launcher.dart';
import '../widgets/calendar_handle.dart';
import '../widgets/calendar_header.dart';
import '../widgets/confirm_delete_logs_dialog.dart';
import '../widgets/daily_agenda.dart';
import '../widgets/month_pager.dart';
import '../widgets/month_year_picker_dialog.dart';

/// Expects a [CalendarBloc] above it in the tree.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with SingleTickerProviderStateMixin {
  static const double _flingVelocity = 300;

  /// Lets the agenda's edit pens open the add/edit popup.
  final _launcher = GlobalKey<AddLogLauncherState>();

  late final AnimationController _expansion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    value: 1,
  );

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  int get _visibleWeeks =>
      MonthGrid.daysFor(
        context.read<CalendarBloc>().state.visibleMonth,
      ).length ~/
      MonthGrid.daysPerWeek;

  void _onDragUpdate(DragUpdateDetails details) {
    final travel = MonthPager.rowHeight * (_visibleWeeks - 1);
    _expansion.value += details.delta.dy / travel;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final expand =
        velocity.abs() > _flingVelocity ? velocity > 0 : _expansion.value > 0.5;
    _expansion.animateTo(expand ? 1 : 0, curve: Curves.easeOut);
  }

  Future<void> _pickMonth() async {
    final bloc = context.read<CalendarBloc>();
    final picked = await showMonthYearPicker(
      context,
      initial: bloc.state.visibleMonth,
      today: bloc.state.today,
    );
    if (picked != null) bloc.add(CalendarMonthChanged(picked));
  }

  Future<void> _deleteLogsInRange() async {
    final bloc = context.read<CalendarBloc>();
    final day = bloc.state.selectedDay;
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: day, end: day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (range == null || !mounted) return;

    final logs = bloc.state.logsBetween(range.start, range.end);
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No logs in that range')));
      return;
    }

    final confirmed = await confirmDeleteLogs(
      context,
      count: logs.length,
      from: range.start,
      to: range.end,
    );
    if (!confirmed || !mounted) return;

    bloc.add(CalendarLogsDeleted(logs));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(logs.length == 1 ? 'Log deleted' : '${logs.length} logs deleted'),
        action: SnackBarAction(
          label: 'Undo',
          // The calendar may have been left by the time Undo is tapped.
          onPressed: () {
            if (!bloc.isClosed) bloc.add(CalendarLogsRestored(logs));
          },
        ),
      ));
  }

  void _toggle() => _expansion.animateTo(_expansion.value > 0.5 ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.of(context).screen,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                BlocSelector<CalendarBloc, CalendarState, DateTime>(
                  selector: (s) => s.visibleMonth,
                  builder: (_, month) => CalendarHeader(
                    month: month,
                    onBack: () => Navigator.of(context).maybePop(),
                    onTitleTap: _pickMonth,
                    onDeleteLogs: _deleteLogsInRange,
                  ),
                ),
                BlocSelector<CalendarBloc, CalendarState, int>(
                  selector: (s) =>
                      MonthGrid.daysFor(s.visibleMonth).length ~/
                      MonthGrid.daysPerWeek,
                  builder: (_, weeks) => TweenAnimationBuilder<double>(
                    tween: Tween(end: weeks.toDouble()),
                    duration: const Duration(milliseconds: 200),
                    builder: (_, animatedWeeks, __) => AnimatedBuilder(
                      animation: _expansion,
                      builder: (_, child) => SizedBox(
                        height: MonthPager.heightFor(
                            animatedWeeks, _expansion.value),
                        child: child,
                      ),
                      child: MonthPager(expansion: _expansion),
                    ),
                  ),
                ),
                CalendarHandle(
                  onDragUpdate: _onDragUpdate,
                  onDragEnd: _onDragEnd,
                  onTap: _toggle,
                ),
                Expanded(
                  child: DailyAgenda(
                    onEdit: (log) => _launcher.currentState?.open(editing: log),
                  ),
                ),
              ],
            ),
            AddLogLauncher(key: _launcher),
          ],
        ),
      ),
    );
  }
}
