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

/// ─────────────────────────────────────────────────────────────
///  APP SHELL
///  Top-level widget that owns navigation state and switches
///  between screens.  All BLoCs are provided here so they survive
///  screen changes.
///
///  Navigation map:
///    Home scene  →  Clock In  /  Clocked In  (driven by ClockBloc state)
///    Calendar is a route pushed over it (the calendar icon of the top bar).
///    Settings is an overlay over it (the gear of the top bar).
///
///  The Calendar and Settings follow the user's "Theme" (Light / Dark, see
///  [ScreenTheme]); the home scene is always itself.
/// ─────────────────────────────────────────────────────────────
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
        // Logs may have been added, edited or deleted in the calendar (a
        // remote day moves the Remote comet, a bonus changes the moon): the
        // home scene underneath is still alive, so calculate its stats again.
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
      // The "Stop alarm" sign lives on the home scene, so when an alarm starts
      // to ring bring that scene to the front: close the calendar and Settings.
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
    // ── Settings overlay ──────────────────────────────────
    // Settings is a flag, not a route, and has no nav bar: the system back
    // gesture closes it instead of leaving the app.
    if (_showSettings) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeSettings();
        },
        // The cubit that changes the bonus balance lives as long as the
        // Settings screen does. Not lazy: nothing on the screen looks it up
        // until the user taps "Adjust bonus balance", and it must have read
        // the balance by then.
        child: BlocProvider(
          lazy: false,
          create: (context) => BankBalanceCubit(
            getLogs: context.read<GetLogsUseCase>(),
            getStartingBalance: context.read<GetStartingBalanceUseCase>(),
            adjustBank: context.read<AdjustBankUseCase>(),
          )..load(),
          // The alarm sound is the clock's setting (the home scene's Alarm
          // button is the same switch), so the switch in Settings reads and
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

    // ── Home scene ────────────────────────────────────────
    return _ClockTabSwitcher(
      onSettingsTap: _openSettings,
      onCalendarTap: _openCalendar,
    );
  }
}

/// Gives the screen below the user's Light / Dark "Theme" (see [ScreenTheme]),
/// and follows it live: picking another one in Settings changes Settings at
/// once. Only the Calendar and Settings are wrapped, never the home scene.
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

/// Shows the [HomeScreen] scene for both clock states (it reads the
/// [ClockBloc] itself), and a spinner / error while loading.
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
