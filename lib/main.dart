import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'app_shell.dart';
import 'core/constants/constants.dart';
import 'data/datasources/database_manager.dart';
import 'data/repositories/active_session_repository_impl.dart';
import 'data/repositories/bank_repository_impl.dart';
import 'data/repositories/log_repository_impl.dart';
import 'data/repositories/user_settings_repository_impl.dart';
import 'data/services/notification_service_impl.dart';
import 'domain/repositories/active_session_repository.dart';
import 'domain/repositories/log_repository.dart';
import 'domain/repositories/user_settings_repository.dart';
import 'domain/use_cases/adjust_bank_use_case.dart';
import 'domain/use_cases/clock_in_use_case.dart';
import 'domain/use_cases/clock_out_use_case.dart';
import 'domain/use_cases/get_day_allowances_use_case.dart';
import 'domain/use_cases/get_logs_use_case.dart';
import 'domain/use_cases/get_starting_balance_use_case.dart';
import 'features/clock/bloc/clock_bloc.dart';
import 'features/clock/bloc/night_stats_cubit.dart';
import 'features/settings/bloc/settings_bloc.dart';
import 'core/services/notification_service.dart';
import 'core/services/alarm_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android 14 and older only let the navigation bar go transparent in this
  // mode (15+ forces it).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  _setupBuilders();

  // Alerts are scheduled as system alarms via the `alarm` package: exact
  // timing, screen wake-up and DND override on Android and iOS.
  final alarmService = AlarmServiceImpl();
  await alarmService.init();

  await _requestAlertPermissions();

  final notificationService =
      NotificationServiceImpl(alarmService: alarmService);
  await notificationService.initialize();

  final dbManager = DatabaseManager();
  final activeSessionRepo = ActiveSessionRepositoryImpl(dbManager);
  final logRepo = LogRepositoryImpl(dbManager);
  final bankRepo = BankRepositoryImpl(dbManager);
  final settingsRepo = UserSettingsRepositoryImpl(dbManager);

  final clockIn = ClockInUseCase(activeSessionRepo);
  final clockOut = ClockOutUseCase(activeSessionRepo);
  final getLogs = GetLogsUseCase(logRepo);
  final getStartingBalance = GetStartingBalanceUseCase(bankRepo);
  final getDayAllowances = GetDayAllowancesUseCase(settingsRepo);
  final adjustBank = AdjustBankUseCase(logRepo, bankRepo);

  SettingsLoaded? initialSettings;
  try {
    initialSettings =
        SettingsLoaded.fromSettings(await settingsRepo.getSettings());
  } catch (_) {
    // SettingsBloc falls back to loading them itself and reports the error.
  }

  runApp(
    ClockApp(
      initialSettings: initialSettings,
      clockIn: clockIn,
      clockOut: clockOut,
      getLogs: getLogs,
      getStartingBalance: getStartingBalance,
      getDayAllowances: getDayAllowances,
      adjustBank: adjustBank,
      activeSessionRepo: activeSessionRepo,
      logRepo: logRepo,
      settingsRepo: settingsRepo,
      notificationService: notificationService,
    ),
  );
}

void _setupBuilders() {
  final dbManager = DatabaseManager();

  ActiveSessionRepository.build = () => ActiveSessionRepositoryImpl(dbManager);
  LogRepository.build = () => LogRepositoryImpl(dbManager);
  UserSettingsRepository.build = () => UserSettingsRepositoryImpl(dbManager);
}

/// Notifications (Android 13+) and exact alarms (Android 12+).
Future<void> _requestAlertPermissions() async {
  await Permission.notification.request();
  if (Platform.isAndroid) {
    await Permission.scheduleExactAlarm.request();
  }
}

class ClockApp extends StatelessWidget {
  final ClockInUseCase clockIn;
  final ClockOutUseCase clockOut;
  final GetLogsUseCase getLogs;
  final GetStartingBalanceUseCase getStartingBalance;
  final GetDayAllowancesUseCase getDayAllowances;
  final AdjustBankUseCase adjustBank;
  final ActiveSessionRepository activeSessionRepo;
  final LogRepository logRepo;
  final UserSettingsRepository settingsRepo;
  final NotificationService notificationService;
  final SettingsLoaded? initialSettings;

  const ClockApp({
    super.key,
    this.initialSettings,
    required this.clockIn,
    required this.clockOut,
    required this.getLogs,
    required this.getStartingBalance,
    required this.getDayAllowances,
    required this.adjustBank,
    required this.activeSessionRepo,
    required this.logRepo,
    required this.settingsRepo,
    required this.notificationService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        RepositoryProvider.value(value: getLogs),
        RepositoryProvider.value(value: getStartingBalance),
        RepositoryProvider.value(value: adjustBank),
        RepositoryProvider<LogRepository>.value(value: logRepo),
        BlocProvider(
          create: (_) => ClockBloc(
            clockIn: clockIn,
            clockOut: clockOut,
            repository: activeSessionRepo,
            settingsRepository: settingsRepo,
            notificationService: notificationService,
          ),
        ),
        BlocProvider(
          create: (_) => NightStatsCubit(
            getLogs: getLogs,
            getStartingBalance: getStartingBalance,
            getDayAllowances: getDayAllowances,
          )..refresh(),
        ),
        BlocProvider(
          create: (_) {
            final bloc = SettingsBloc(
              settingsRepo: settingsRepo,
              logRepo: logRepo,
              initial: initialSettings,
            );
            if (initialSettings == null) bloc.add(const SettingsStarted());
            return bloc;
          },
        ),
      ],
      child: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, settingsState) {
          final accentColor = settingsState is SettingsLoaded
              ? settingsState.accentColor
              : AppColors.accent;

          return MaterialApp(
            title: 'Clock Out',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              scaffoldBackgroundColor: AppColors.background,
              colorScheme: ColorScheme.dark(
                primary: accentColor,
                secondary: accentColor,
                surface: AppColors.surface,
              ),
              fontFamily: 'Roboto',
              useMaterial3: true,
            ),
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
