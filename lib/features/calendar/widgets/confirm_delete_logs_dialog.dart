import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';

/// True when the user confirms. [count] is how many logs will go.
Future<bool> confirmDeleteLogs(
  BuildContext context, {
  required int count,
  required DateTime from,
  required DateTime to,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => ConfirmDeleteLogsDialog(count: count, from: from, to: to),
  );
  return confirmed ?? false;
}

class ConfirmDeleteLogsDialog extends StatelessWidget {
  final int count;
  final DateTime from;
  final DateTime to;

  const ConfirmDeleteLogsDialog({
    super.key,
    required this.count,
    required this.from,
    required this.to,
  });

  static const cancelKey = ValueKey('delete-logs-cancel');
  static const confirmKey = ValueKey('delete-logs-confirm');

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);
    final noun = count == 1 ? 'log' : 'logs';

    return Dialog(
      backgroundColor: palette.screen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete $count $noun?',
              style: AppTextStyles.popupTitle.copyWith(color: palette.text),
            ),
            const SizedBox(height: 10),
            Text(
              '${DateFormatter.slashDate(from)}  to  '
              '${DateFormatter.slashDate(to)}',
              style: AppTextStyles.popupButton.copyWith(color: palette.textSoft),
            ),
            const SizedBox(height: 4),
            Text(
              'This can\'t be undone.',
              style: AppTextStyles.popupButton.copyWith(color: palette.detail),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: cancelKey,
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Cancel',
                    style: AppTextStyles.popupButton
                        .copyWith(color: palette.textSoft),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: confirmKey,
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    'Delete',
                    style: AppTextStyles.popupButton
                        .copyWith(color: AppColors.lateRed),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
