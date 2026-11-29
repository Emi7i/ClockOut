import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/repositories/log_repository.dart';
import '../domain/use_cases/get_logs_use_case.dart';
import '../domain/use_cases/get_starting_balance_use_case.dart';
import '../features/calendar/bloc/calendar_bloc.dart';
import '../features/calendar/screens/calendar_screen.dart';
import '../features/clock/bloc/clock_bloc.dart';
import '../features/clock/bloc/night_stats_cubit.dart';
import '../features/clock/screens/alarm_ringing_screen.dart';
import '../features/clock/screens/home_screen.dart';
import '../features/logs/bloc/logs_bloc.dart';
import '../features/logs/screens/logs_screen.dart';
import '../features/settings/screens/settings_screen.dart';

/// ─────────────────────────────────────────────────────────────
///  APP SHELL
///  Top-level widget that owns navigation state and switches
///  between screens.  All BLoCs are provided here so they survive
///  tab changes.
///
///  Navigation map:
///    Tab 0  →  Clock In  /  Clocked In  (driven by ClockBloc state)
///    Tab 1  →  Logs
///    Settings is a sub-page pushed over any tab.
/// ─────────────────────────────────────────────────────────────
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _navIndex = 0;
  bool _showSettings = false;
  bool _ringingScreenOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initial sync on app start
    context.read<ClockBloc>().add(const ClockStarted());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Sync state whenever app comes back to foreground
      context.read<ClockBloc>().add(const ClockStarted());
    }
  }

  void _onNavTap(int index) {
    // Log entries can be added (clock out) or deleted (settings) from other
    // tabs, so refresh the cached list whenever the Logs tab is opened.
    if (index == 1 && _navIndex != 1) {
      context.read<LogsBloc>().add(const LogsStarted());
    }
    setState(() {
      _navIndex = index;
      _showSettings = false;
    });
  }

  void _openCalendar() {
    final nightStats = context.read<NightStatsCubit>();
    Navigator.of(context)
        .push(MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) => CalendarBloc(
          getLogs: context.read<GetLogsUseCase>(),
          getStartingBalance: context.read<GetStartingBalanceUseCase>(),
          repository: context.read<LogRepository>(),
        )..add(const CalendarStarted()),
        child: const CalendarScreen(),
      ),
    ))
        // Logs may have been added, edited or deleted in the calendar (a
        // remote day moves the Remote comet, a bonus changes the moon): the
        // home scene underneath is still alive, so calculate its stats again.
        .then((_) => nightStats.refresh());
  }

  void _openSettings() => setState(() => _showSettings = true);
  void _closeSettings() => setState(() => _showSettings = false);

  bool _isRinging(ClockState state) => state is ClockActive && state.isRinging;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClockBloc, ClockState>(
      listenWhen: (previous, current) =>
          _isRinging(previous) != _isRinging(current),
      listener: (context, state) {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (_isRinging(state) && !_ringingScreenOpen) {
          _ringingScreenOpen = true;
          navigator
              .push(MaterialPageRoute(
                builder: (_) => const AlarmRingingScreen(),
                fullscreenDialog: true,
              ))
              .then((_) => _ringingScreenOpen = false);
        } else if (!_isRinging(state) && _ringingScreenOpen) {
          _ringingScreenOpen = false;
          navigator.pop();
        }
      },
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    // ── Settings overlay ──────────────────────────────────
    if (_showSettings) {
      return SettingsScreen(
        onBack: _closeSettings,
        navIndex: _navIndex,
        onNavTap: _onNavTap,
      );
    }

    // ── Tab content ───────────────────────────────────────
    return switch (_navIndex) {
      0 => _ClockTabSwitcher(
          onSettingsTap: _openSettings,
          onCalendarTap: _openCalendar,
          navIndex: _navIndex,
          onNavTap: _onNavTap,
        ),
      1 => LogsScreen(
          onSettingsTap: _openSettings,
          navIndex: _navIndex,
          onNavTap: _onNavTap,
        ),
      _ => _ClockTabSwitcher(
          onSettingsTap: _openSettings,
          onCalendarTap: _openCalendar,
          navIndex: _navIndex,
          onNavTap: _onNavTap,
        ),
    };
  }
}

/// Shows the [HomeScreen] scene for both clock states (it reads the
/// [ClockBloc] itself), and a spinner / error while loading.
class _ClockTabSwitcher extends StatelessWidget {
  final VoidCallback onSettingsTap;
  final VoidCallback onCalendarTap;
  final int navIndex;
  final ValueChanged<int> onNavTap;

  const _ClockTabSwitcher({
    required this.onSettingsTap,
    required this.onCalendarTap,
    required this.navIndex,
    required this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ClockBloc, ClockState>(
      builder: (context, state) => switch (state) {
        ClockActive() || ClockIdle() => HomeScreen(
            onSettingsTap: onSettingsTap,
            onCalendarTap: onCalendarTap,
          ),
        ClockLoading() => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        ClockError(message: var msg) => Scaffold(
            body: Center(child: Text(msg)),
          ),
      },
    );
  }
}
