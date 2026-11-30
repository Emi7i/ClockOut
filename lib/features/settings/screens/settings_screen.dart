import 'dart:io';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/constants.dart';
import '../../../domain/entities/app_theme_mode.dart';
import '../../logs/bloc/logs_bloc.dart';
import '../bloc/bank_balance_cubit.dart';
import '../bloc/settings_bloc.dart';
import '../widgets/bank_balance_editor.dart';
import '../widgets/day_count_editor.dart';
import '../widgets/settings_dropdown_row.dart';
import '../widgets/settings_row.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/settings_section_header.dart';
import '../widgets/delete_logs_button.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS SCREEN
///  Dressed from the Figma "Settings screen mock" (node 118:646): a white "<"
///  and title, then four sections ("> ui", "> shift timer",
///  "> work rules", "> other"), each a list of dark setting cards. The delete
///  button (still red) is the last item of "> other".
///  There is no bottom nav bar: the "<", or the system back gesture
///  (handled by `AppShell`), leaves.
///
///  Everything is laid out in the mock's design px (a 369-wide frame) and
///  scaled by the screen's width, like the home scene's top bar.
/// ─────────────────────────────────────────────────────────────
class SettingsScreen extends StatelessWidget {
  final VoidCallback onBack;

  /// Whether the alarm sound is on, and what to do when the user flips it. The
  /// setting belongs to the clock (the home scene's Alarm button is the same
  /// switch), which this feature may not know about, so `AppShell` hands both in.
  final bool alarmSoundEnabled;
  final ValueChanged<bool> onAlarmSoundChanged;

  const SettingsScreen({
    super.key,
    required this.onBack,
    required this.alarmSoundEnabled,
    required this.onAlarmSoundChanged,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final accentColor = state is SettingsLoaded
            ? state.accentColor
            : Theme.of(context).colorScheme.primary;

        return Scaffold(
          backgroundColor: AppPalette.of(context).screen,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Design px -> dp.
                final s =
                    constraints.maxWidth / AppDimensions.settingsDesignWidth;

                // The value at the right of a card, in the accent colour.
                Widget value(String text) => Text(
                      text,
                      style: AppTextStyles.settingValue
                          .copyWith(color: accentColor, fontSize: 20 * s),
                    );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Header: white "<" + title ───────────────
                    _SettingsHeader(onBack: onBack, scale: s),

                    // ── Sections ────────────────────────────────
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // ── > ui ───────────────────────────
                            _section(s, 'ui', [
                              SettingsRow(
                                icon: Icons.palette_outlined,
                                label: 'Pick accent Color',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () => _showColorPicker(context, state),
                              ),
                              SettingsRow(
                                icon: Icons.access_time_rounded,
                                label: 'Pick clock format',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () => context
                                    .read<SettingsBloc>()
                                    .add(const ClockFormatToggled()),
                                trailing: state is SettingsLoaded
                                    ? value(state.is12HourFormat ? '12h' : '24h')
                                    : null,
                              ),
                              SettingsDropdownRow<AppThemeMode>(
                                icon: Icons.brightness_6_outlined,
                                label: 'Theme',
                                accentColor: accentColor,
                                scale: s,
                                value: state is SettingsLoaded
                                    ? state.themeMode
                                    : AppThemeMode.dark,
                                options: const {
                                  AppThemeMode.light: 'Light',
                                  AppThemeMode.dark: 'Dark',
                                },
                                onChanged: (mode) => context
                                    .read<SettingsBloc>()
                                    .add(ThemeModeChanged(mode)),
                              ),
                            ]),

                            // ── > shift timer ──────────────────
                            _section(s, 'shift timer', [
                              SettingsRow(
                                icon: Icons.more_time_rounded,
                                label: 'Pick time delay',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () => _showDelayPicker(context, state),
                                trailing: state is SettingsLoaded
                                    ? value('+ ${state.alarmDelayMinutes}m')
                                    : null,
                              ),
                              // The same switch as the Alarm button of the home
                              // scene; the whole card flips it, like the clock
                              // format.
                              SettingsRow(
                                icon: Icons.volume_up_outlined,
                                label: 'Alarm sound',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () =>
                                    onAlarmSoundChanged(!alarmSoundEnabled),
                                trailing: Switch(
                                  value: alarmSoundEnabled,
                                  onChanged: onAlarmSoundChanged,
                                  activeTrackColor: accentColor,
                                  // Dark on a pale accent (lime), white otherwise.
                                  activeThumbColor:
                                      ThemeData.estimateBrightnessForColor(
                                                  accentColor) ==
                                              Brightness.light
                                          ? AppColors.background
                                          : AppColors.textPrimary,
                                  inactiveTrackColor: AppPalette.of(context).field,
                                  inactiveThumbColor: AppPalette.of(context).detail,
                                ),
                              ),
                            ]),

                            // ── > work rules ───────────────────
                            _section(s, 'work rules', [
                              // No value on the right: the balance is not a
                              // setting, and the dialog asks first (see
                              // _adjustBonusBalance).
                              SettingsRow(
                                icon: Icons.account_balance_wallet_outlined,
                                label: 'Adjust bonus balance',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () => _adjustBonusBalance(context),
                              ),
                              SettingsRow(
                                icon: Icons.beach_access_outlined,
                                label: 'Vacation days per year',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () =>
                                    _showVacationDaysPicker(context, state),
                                trailing: state is SettingsLoaded
                                    ? value(DayCountEditor.label(
                                        state.annualVacationDays))
                                    : null,
                              ),
                              SettingsRow(
                                icon: Icons.home_work_outlined,
                                label: 'Remote days per week',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () =>
                                    _showRemoteDaysPicker(context, state),
                                trailing: state is SettingsLoaded
                                    ? value(DayCountEditor.label(
                                        state.remoteDaysPerWeek))
                                    : null,
                              ),
                            ]),

                            // ── > other ────────────────────────
                            _section(s, 'other', [
                              SettingsRow(
                                icon: Icons.notification_important_outlined,
                                label: 'Fix delayed alerts',
                                accentColor: accentColor,
                                scale: s,
                                onTap: () =>
                                    _requestAdvancedPermissions(context),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: accentColor.withValues(alpha: 0.5),
                                ),
                              ),
                              DeleteLogsButton(
                                scale: s,
                                onConfirmed: () => context
                                    .read<LogsBloc>()
                                    .add(const LogsDeleteAllRequested()),
                              ),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ── Layout ────────────────────────────────────────────────

  /// One section: its heading, then its cards, then the gap before the next
  /// section. The heading starts further left than the cards but both end at
  /// the same right edge, as in the mock. [s] is the screen's scale.
  static Widget _section(double s, String name, List<Widget> cards) {
    final right = (AppDimensions.settingsDesignWidth -
            AppDimensions.settingCardLeft -
            AppDimensions.settingCardWidth) *
        s;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppDimensions.settingSectionLeft * s,
            right: right,
          ),
          child: SettingsSectionHeader(name: name, scale: s),
        ),
        for (final card in cards)
          Padding(
            padding: EdgeInsets.only(
              top: AppDimensions.settingCardGap * s,
              left: AppDimensions.settingCardLeft * s,
              right: right,
            ),
            child: card,
          ),
        SizedBox(height: AppDimensions.settingSectionGap * s),
      ],
    );
  }

  // ── Helpers ───────────────────────────────────────────────

  /// "Fix delayed alerts". Late alerts come from three things: no notification
  /// permission, no exact-alarm permission, and Android's battery optimisation
  /// putting the app to sleep (Doze), which is the usual culprit and the one
  /// that needs asking for. Everything that is still missing is asked for; the
  /// user always gets an answer, because when all of it is already granted
  /// the system shows nothing and the button would look broken.
  void _requestAdvancedPermissions(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    void say(String text) => messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    final notifications = await Permission.notification.request();
    var needsSystemSettings = notifications.isPermanentlyDenied;
    var allGranted = notifications.isGranted;

    if (Platform.isAndroid) {
      final exact = await Permission.scheduleExactAlarm.request();
      if (!exact.isGranted) {
        // This permission can only be granted from system settings on
        // most Android versions.
        needsSystemSettings = true;
        allGranted = false;
      }

      // Ask Android not to put the app to sleep. Shows the system's "Allow
      // app to always run in the background?" prompt, unless already allowed.
      final battery = await Permission.ignoreBatteryOptimizations.request();
      if (!battery.isGranted) allGranted = false;
    }

    if (needsSystemSettings) {
      say('Allow the missing permissions in the app settings.');
      await openAppSettings();
    } else if (allGranted) {
      say('Alerts are already set up to arrive on time.');
    } else {
      say('Allow everything above so alerts arrive on time.');
    }
  }

  void _showColorPicker(BuildContext context, SettingsState state) {
    if (state is! SettingsLoaded) return;

    final settingsBloc = context.read<SettingsBloc>();
    Color tempColor = state.accentColor;

    // Always offer a quick way back to the app's original default, even if
    // it's fallen out of (or never entered) the recently-picked history.
    final swatches = [
      ...state.recentColors,
      if (!state.recentColors
          .any((c) => c.toARGB32() == AppColors.accent.toARGB32()))
        AppColors.accent,
    ];

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return SettingsDialog(
            title: 'Pick accent color',
            confirmLabel: 'Save',
            confirmColor: tempColor,
            onConfirm: () => settingsBloc.add(AccentColorChanged(tempColor)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColorPicker(
                  pickerColor: tempColor,
                  onColorChanged: (color) => setState(() => tempColor = color),
                  // The picker's width is fixed; never wider than the room.
                  colorPickerWidth:
                      math.min(300, SettingsDialog.contentWidth(context)),
                  enableAlpha: false,
                  // The picker's own label is a Flutter-material dropdown that
                  // cannot find its Material under `material_ui` (it throws in
                  // debug builds), so the hex code is plain text instead.
                  labelTypes: const [],
                  pickerAreaHeightPercent: 0.7,
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                Text(
                  colorToHex(tempColor,
                      includeHashSign: true, enableAlpha: false),
                  style: AppTextStyles.agendaEventTitle
                      .copyWith(color: AppPalette.of(context).text),
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Recent',
                      style: AppTextStyles.agendaEventDetail
                          .copyWith(color: AppPalette.of(context).detail)),
                ),
                const SizedBox(height: AppDimensions.spaceXs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final recent in swatches)
                      GestureDetector(
                        onTap: () => setState(() => tempColor = recent),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: recent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: recent.toARGB32() == tempColor.toARGB32()
                                  ? AppPalette.of(context).text
                                  : AppPalette.of(context).border,
                              width: recent.toARGB32() == tempColor.toARGB32()
                                  ? 3
                                  : 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Changing the balance changes what the Night moon and the calendar show, so
  /// the user is asked first. Only "Continue" opens the dialog that takes the
  /// numbers; Cancel (or tapping outside) ends here.
  Future<void> _adjustBonusBalance(BuildContext context) async {
    // Read before the dialog opens: a dialog is a sibling route of the app
    // shell, so it cannot find the cubit through its own context.
    final bank = context.read<BankBalanceCubit>();
    if (bank.state.balance == null) return; // still being read

    var understood = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SettingsDialog(
        title: 'Adjust bonus balance',
        confirmLabel: 'Continue',
        onConfirm: () => understood = true,
        child: Text(
          _bankWarning,
          textAlign: TextAlign.center,
          style: AppTextStyles.agendaEventDetail
              .copyWith(color: AppPalette.of(dialogContext).detail),
        ),
      ),
    );

    // Opened from here, after the warning has closed: opening it from inside
    // onConfirm would let the warning's own pop close the new dialog instead.
    if (!understood || !context.mounted) return;
    _showBankPicker(context, bank.state);
  }

  static const String _bankWarning =
      'Changing this will change your current balance. '
      'Are you sure you want to continue?';

  void _showBankPicker(BuildContext context, BankBalanceState state) {
    final current = state.balance;
    if (current == null) return; // still being read

    // Read before the dialog opens: a dialog is a sibling route of the app
    // shell, so it cannot find the cubit through its own context.
    final bank = context.read<BankBalanceCubit>();
    Duration wanted = current;

    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        title: 'Adjust bonus balance',
        confirmLabel: 'Set',
        // Untouched, `wanted` is still the current balance: nothing is written.
        onConfirm: () => bank.adjustTo(wanted),
        child: BankBalanceEditor(
          current: current,
          onChanged: (balance) => wanted = balance,
        ),
      ),
    );
  }

  void _showVacationDaysPicker(BuildContext context, SettingsState state) {
    if (state is! SettingsLoaded) return;

    final settingsBloc = context.read<SettingsBloc>();
    // Untouched, this is still the current allowance: setting it again writes
    // the same number.
    int days = state.annualVacationDays;

    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        title: 'Vacation days per year',
        confirmLabel: 'Set',
        onConfirm: () => settingsBloc.add(VacationDaysChanged(days)),
        child: DayCountEditor(
          initial: days,
          min: AppConstants.minAnnualVacationDays,
          max: AppConstants.maxAnnualVacationDays,
          note: 'Counted from January 1. each year',
          onChanged: (value) => days = value,
        ),
      ),
    );
  }

  void _showRemoteDaysPicker(BuildContext context, SettingsState state) {
    if (state is! SettingsLoaded) return;

    final settingsBloc = context.read<SettingsBloc>();
    // Untouched, this is still the current allowance: setting it again writes
    // the same number.
    int days = state.remoteDaysPerWeek;

    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        title: 'Remote days per week',
        confirmLabel: 'Set',
        onConfirm: () => settingsBloc.add(RemoteDaysChanged(days)),
        child: DayCountEditor(
          initial: days,
          min: AppConstants.minRemoteDaysPerWeek,
          max: AppConstants.maxRemoteDaysPerWeek,
          onChanged: (value) => days = value,
        ),
      ),
    );
  }

  void _showDelayPicker(BuildContext context, SettingsState state) {
    if (state is! SettingsLoaded) return;

    final settingsBloc = context.read<SettingsBloc>();
    int tempDelay = state.alarmDelayMinutes;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return SettingsDialog(
            title: 'Alarm delay',
            confirmLabel: 'Set',
            onConfirm: () => settingsBloc.add(TimeDelayChanged(tempDelay)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tempDelay >= 60
                      ? "${(tempDelay / 60).floor()}h ${tempDelay % 60}m"
                      : "$tempDelay minutes",
                  style: AppTextStyles.readoutValue
                      .copyWith(color: state.accentColor),
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                Slider(
                  value: tempDelay.toDouble(),
                  min: 1,
                  max: 180,
                  divisions: 179,
                  activeColor: state.accentColor,
                  inactiveColor: AppPalette.of(context).field,
                  onChanged: (val) {
                    setState(() => tempDelay = val.toInt());
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Settings header ───────────────────────────────────────────
/// A plain white "<" (text, not an image) and the white "Settings" title, placed
/// as in the Figma mock (369-wide frame) and scaled by the screen's width. The
/// "<" has the title's font and size, and a tap area of at least 48 dp centred
/// on it.
class _SettingsHeader extends StatelessWidget {
  final VoidCallback onBack;
  final double scale;

  const _SettingsHeader({required this.onBack, required this.scale});

  // Figma: where the arrow is centred, the title's left edge and its centre
  // line; the first section heading starts at y=85.
  static const double _arrowCenterX = 42.6;

  // Iceland draws its "<" low: measured, its middle sits 4.6 px under the middle
  // of the title's letters (between the capital's and the lower case's), so the
  // arrow is lifted by that to read as one line with the title.
  static const double _arrowLift = 4.6;
  static const double _titleLeft = 91;
  static const double _titleCenterY = 38.5;
  static const double _height = 85;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final tap = math.max(48.0, 40 * s);

    return SizedBox(
      height: _height * s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ── Back "<" ──────────────────────────────────
          Positioned(
            left: _arrowCenterX * s - tap / 2,
            top: _titleCenterY * s - tap / 2,
            width: tap,
            height: tap,
            child: Semantics(
              label: 'Back',
              button: true,
              onTap: onBack,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onBack,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, -_arrowLift * s),
                    child: Text(
                      '<',
                      style: AppTextStyles.settingsTitle.copyWith(
                          fontSize: 40 * s, color: AppPalette.of(context).text),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Title ─────────────────────────────────────
          Positioned(
            left: _titleLeft * s,
            top: 0,
            height: _titleCenterY * 2 * s,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Settings',
                style: AppTextStyles.settingsTitle.copyWith(
                    fontSize: 40 * s, color: AppPalette.of(context).text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
