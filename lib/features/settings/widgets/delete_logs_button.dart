import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import 'settings_dialog.dart';

class DeleteLogsButton extends StatelessWidget {
  final VoidCallback onConfirmed;

  final double scale;

  final String label = 'Delete all Logs';
  final String confirmMessage =
      'This will permanently delete all clock logs. Continue?';

  const DeleteLogsButton({super.key, required this.onConfirmed, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius:
          BorderRadius.circular(AppDimensions.settingCardRadius * scale),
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
          height: AppDimensions.settingRowHeight * scale,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.destructiveButton
                  .copyWith(fontSize: 16 * scale),
            ),
          ),
        ),
      ),
    );
  }

  void _confirm(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => SettingsDialog(
        title: 'Delete all logs?',
        confirmLabel: 'Delete',
        confirmColor: AppColors.negative,
        onConfirm: onConfirmed,
        child: Text(
          confirmMessage,
          textAlign: TextAlign.center,
          style: AppTextStyles.agendaEventDetail
              .copyWith(color: AppPalette.of(dialogContext).detail),
        ),
      ),
    );
  }
}
