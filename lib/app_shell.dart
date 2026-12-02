import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'common_widgets/common_widgets.dart';
import '../domain/entities/app_theme_mode.dart';
import '../domain/repositories/log_repository.dart';
import '../domain/use_cases/adjust_bank_use_case.dart';
import '../domain/use_cases/get_logs_use_case.dart';
import '../domain/use_cases/get_starting_balance_use_case.dart';
import '../features/calendar/bloc/calendar_bloc.dart';
import '../features/calendar/screens/calendar_screen.dart';
import '../features/clock/bloc/clock_bloc.dart';
import '../features/clock/bloc/night_stats_cubit.dart';
import '../features/clock/screens/home_screen.dart';
import '../features/settings/bloc/bank_balance_cubit.dart';
import '../features/settings/bloc/settings_bloc.dart';
import '../features/settings/screens/settings_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  bool _showSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
      // Sync state whenever the app comes back to foreground.
      context.read<ClockBloc>().add(const ClockStarted());
    }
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
        child: const _Themed(child: CalendarScreen()),
      ),
    ))
        // Logs may have changed in the calendar: the home scene underneath is
        // still alive, so calculate its stats again.
        .then((_) => nightStats.refresh());
  }

  void _openSettings() => setState(() => _showSettings = true);
  void _closeSettings() => setState(() => _showSettings = false);

  bool _isRinging(ClockState state) => state is ClockActive && state.isRinging;

  bool _alarmSound(ClockState state) => switch (state) {
        ClockIdle(:final alarmEnabled) => alarmEnabled,
        ClockActive(:final alarmEnabled) => alarmEnabled,
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClockBloc, ClockState>(
      // The "Stop alarm" sign lives on the home scene: close the calendar and
      // Settings.
      listenWhen: (previous, current) =>
          !_isRinging(previous) && _isRinging(current),
      listener: (context, state) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        if (_showSettings) setState(() => _showSettings = false);
      },
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    // Settings is a flag, not a route: the system back gesture closes it
    // instead of leaving the app.
    if (_showSettings) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeSettings();
        },
        // Not lazy: nothing looks it up until "Adjust bonus balance" is tapped,
        // and it must have read the balance by then.
        child: BlocProvider(
          lazy: false,
          create: (context) => BankBalanceCubit(
            getLogs: context.read<GetLogsUseCase>(),
            getStartingBalance: context.read<GetStartingBalanceUseCase>(),
            adjustBank: context.read<AdjustBankUseCase>(),
          )..load(),
          // The alarm sound is the clock's setting, so the Settings switch
          // flips it through ClockBloc.
          child: BlocBuilder<ClockBloc, ClockState>(
            // Not on every tick of a running shift.
            buildWhen: (previous, current) =>
                _alarmSound(previous) != _alarmSound(current),
            builder: (context, clock) => _Themed(
              child: SettingsScreen(
                onBack: _closeSettings,
                alarmSoundEnabled: _alarmSound(clock),
                onAlarmSoundChanged: (enabled) => context
                    .read<ClockBloc>()
                    .add(AlarmToggled(enabled: enabled)),
              ),
            ),
          ),
        ),
      );
    }

    return _ClockTabSwitcher(
      onSettingsTap: _openSettings,
      onCalendarTap: _openCalendar,
    );
  }
}

/// Gives the Calendar and Settings (never the home scene) the user's Light /
/// Dark theme.
class _Themed extends StatelessWidget {
  final Widget child;
  const _Themed({required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      buildWhen: (a, b) => _isLight(a) != _isLight(b),
      builder: (context, state) =>
          ScreenTheme(light: _isLight(state), child: child),
    );
  }

  static bool _isLight(SettingsState s) =>
      s is SettingsLoaded && s.themeMode == AppThemeMode.light;
}

class _ClockTabSwitcher extends StatelessWidget {
  final VoidCallback onSettingsTap;
  final VoidCallback onCalendarTap;

  const _ClockTabSwitcher({
    required this.onSettingsTap,
    required this.onCalendarTap,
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
