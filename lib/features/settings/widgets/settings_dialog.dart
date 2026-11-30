import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS DIALOG
///  The window every Settings pop-up uses (accent colour, alarm delay, delete
///  all logs), dressed like the calendar's add/edit popup: near-black card, a
///  hairline in the accent, a title with a short accent underline and a grey
///  Cancel next to a coloured confirm button.
///
///  [onConfirm] runs when the confirm button is pressed, then the dialog
///  closes. Cancel just closes it.
///
///  Parameters:
///    [title]          – heading
///    [child]          – the content between the title and the buttons
///    [confirmLabel]   – "Save", "Set", "Delete" …
///    [confirmColor]   – fill of the confirm button (default: the accent;
///                       the delete dialog passes [AppColors.negative])
/// ─────────────────────────────────────────────────────────────
class SettingsDialog extends StatelessWidget {
  final String title;
  final Widget child;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final Color? confirmColor;

  const SettingsDialog({
    super.key,
    required this.title,
    required this.child,
    required this.confirmLabel,
    required this.onConfirm,
    this.confirmColor,
  });

  static const double _maxWidth = 360;
  static const double _sideInset = AppDimensions.spaceMd;
  static const double _sidePadding = 20;

  /// How wide [child] can be: the dialog's width on this screen minus its
  /// padding. Content with a fixed width (the colour picker) sizes itself by it.
  static double contentWidth(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).width;
    return math.min(_maxWidth, screen - 2 * _sideInset) - 2 * _sidePadding;
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);

    return Dialog(
      backgroundColor: palette.screen,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: _sideInset,
        vertical: AppDimensions.spaceMd,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 22, _sidePadding, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppTextStyles.popupTitle.copyWith(color: palette.text),
              ),
              const SizedBox(height: 10),
              Container(
                width: 24,
                height: 2,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(height: 18),
              Flexible(child: SingleChildScrollView(child: child)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: 'Cancel',
                      color: palette.cancel,
                      // The grey button's label is the look's text colour.
                      labelColor: palette.text,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSm),
                  Expanded(
                    child: _DialogButton(
                      label: confirmLabel,
                      color: confirmColor ?? accent,
                      onTap: () {
                        onConfirm();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded, filled button. Its label turns dark on a light fill (a pale
/// accent such as lime would be unreadable with white text).
class _DialogButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  /// The label colour; by default dark on a light fill and white on a dark one.
  final Color? labelColor;

  const _DialogButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    final onColor = ThemeData.estimateBrightnessForColor(color) ==
            Brightness.light
        ? AppColors.background
        : AppColors.textPrimary;
    final labelColor = this.labelColor ?? onColor;

    return SizedBox(
      height: AppDimensions.dialogButtonHeight,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.dialogButton.copyWith(color: labelColor),
            ),
          ),
        ),
      ),
    );
  }
}
