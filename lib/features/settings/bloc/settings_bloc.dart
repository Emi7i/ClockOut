import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/app_theme_mode.dart';
import '../../../domain/entities/user_settings.dart';
import '../../../domain/repositories/user_settings_repository.dart';

part 'settings_event.dart';
part 'settings_state.dart';

/// Maximum number of distinct recently-picked accent colours to remember.
const int _maxRecentColors = 5;

/// ─────────────────────────────────────────────────────────────
///  SETTINGS BLOC
///  Manages accent colour, clock format, theme, alarm delay, vacation days a
///  year and remote days a week.
/// ─────────────────────────────────────────────────────────────
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final UserSettingsRepository _settingsRepo;

  SettingsBloc({
    required UserSettingsRepository settingsRepo,
  })  : _settingsRepo = settingsRepo,
        super(const SettingsLoading()) {
    on<SettingsStarted>(_onStarted);
    on<AccentColorChanged>(_onAccentColorChanged);
    on<ClockFormatToggled>(_onClockFormatToggled);
    on<TimeDelayChanged>(_onTimeDelayChanged);
    on<VacationDaysChanged>(_onVacationDaysChanged);
    on<RemoteDaysChanged>(_onRemoteDaysChanged);
    on<ThemeModeChanged>(_onThemeModeChanged);
  }

  Future<void> _onStarted(
      SettingsStarted _, Emitter<SettingsState> emit) async {
    try {
      final settings = await _settingsRepo.getSettings();
      emit(SettingsLoaded(
        accentColor: Color(settings.accentColorHex),
        is12HourFormat: settings.is12HourFormat,
        alarmDelayMinutes: settings.alarmDelayMinutes,
        recentColors: settings.recentAccentColors.map(Color.new).toList(),
        annualVacationDays: settings.annualVacationDays,
        remoteDaysPerWeek: settings.remoteDaysPerWeek,
        themeMode: settings.themeMode,
      ));
    } catch (e) {
      emit(SettingsError(e.toString()));
    }
  }

  Future<void> _onAccentColorChanged(
    AccentColorChanged event,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      final updatedRecentHex = _withRecentColor(
        loaded.recentColors.map((c) => c.toARGB32()).toList(),
        event.color.toARGB32(),
      );
      final updated = loaded.copyWith(
        accentColor: event.color,
        recentColors: updatedRecentHex.map(Color.new).toList(),
      );
      await _save(updated, emit);
    }
  }

  Future<void> _onClockFormatToggled(
    ClockFormatToggled _,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      await _save(loaded.copyWith(is12HourFormat: !loaded.is12HourFormat), emit);
    }
  }

  Future<void> _onTimeDelayChanged(
    TimeDelayChanged event,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      await _save(loaded.copyWith(alarmDelayMinutes: event.minutes), emit);
    }
  }

  Future<void> _onVacationDaysChanged(
    VacationDaysChanged event,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      final days = event.days.clamp(
        AppConstants.minAnnualVacationDays,
        AppConstants.maxAnnualVacationDays,
      );
      await _save(loaded.copyWith(annualVacationDays: days), emit);
    }
  }

  Future<void> _onRemoteDaysChanged(
    RemoteDaysChanged event,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      final days = event.days.clamp(
        AppConstants.minRemoteDaysPerWeek,
        AppConstants.maxRemoteDaysPerWeek,
      );
      await _save(loaded.copyWith(remoteDaysPerWeek: days), emit);
    }
  }

  Future<void> _onThemeModeChanged(
    ThemeModeChanged event,
    Emitter<SettingsState> emit,
  ) async {
    if (state case SettingsLoaded loaded) {
      await _save(loaded.copyWith(themeMode: event.mode), emit);
    }
  }

  /// Shows [updated] and writes the WHOLE settings row. Every handler goes
  /// through here so none can forget a field and quietly reset it.
  Future<void> _save(
    SettingsLoaded updated,
    Emitter<SettingsState> emit,
  ) async {
    emit(updated);
    await _settingsRepo.updateSettings(UserSettings(
      accentColorHex: updated.accentColor.toARGB32(),
      is12HourFormat: updated.is12HourFormat,
      alarmDelayMinutes: updated.alarmDelayMinutes,
      recentAccentColors:
          updated.recentColors.map((c) => c.toARGB32()).toList(),
      annualVacationDays: updated.annualVacationDays,
      remoteDaysPerWeek: updated.remoteDaysPerWeek,
      themeMode: updated.themeMode,
    ));
  }

  /// Moves [newColorHex] to the front of [current], removing any earlier
  /// occurrence, and caps the result at [_maxRecentColors].
  List<int> _withRecentColor(List<int> current, int newColorHex) {
    final updated = [newColorHex, ...current.where((c) => c != newColorHex)];
    return updated.take(_maxRecentColors).toList();
  }
}
