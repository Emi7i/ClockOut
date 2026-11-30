import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import 'settings_dialog.dart';

/// ─────────────────────────────────────────────────────────────
///  DELETE LOGS BUTTON
///  Red-outlined button at the bottom of Settings.
///  Shows a confirmation dialog before firing [onConfirmed].
///  Swap [label] or [confirmMessage] to change copy.
/// ─────────────────────────────────────────────────────────────
class DeleteLogsButton extends StatelessWidget {
  final VoidCallback onConfirmed;

  /// ← Change button copy here
  final String label = 'Delete all Logs';
  final String confirmMessage =
      'This will permanently delete all clock logs. Continue?';

  const DeleteLogsButton({super.key, required this.onConfirmed});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      side: const BorderSide(color: AppColors.negative),
    );

    return Material(
      color: AppColors.negative.withValues(alpha: 0.08),
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _confirm(context),
        customBorder: shape,
        splashColor: AppColors.negative.withValues(alpha: 0.18),
        child: SizedBox(
          width: double.infinity,
          height: AppDimensions.settingRowHeight - 8,
          child: Center(
            child: Text(label, style: AppTextStyles.destructiveButton),
          ),
        ),
      ),
    );
  }

  void _confirm(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        title: 'Delete all logs?',
        confirmLabel: 'Delete',
        confirmColor: AppColors.negative,
        onConfirm: onConfirmed,
        child: Text(
          confirmMessage,
          textAlign: TextAlign.center,
          style: AppTextStyles.agendaEventDetail,
        ),
      ),
    );
  }
}
