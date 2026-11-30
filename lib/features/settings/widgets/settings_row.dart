import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS ROW
///  A dark rounded row (like the calendar's agenda rows): the icon in a small
///  square on the left, the label, and an optional trailing widget.
///  Add a new settings entry by adding a [SettingsRow] in
///  SettingsScreen — no other changes needed.
/// ─────────────────────────────────────────────────────────────
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accentColor;

  /// Optional widget on the far right (e.g. "12h" / "+15" label).
  final Widget? trailing;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? Theme.of(context).colorScheme.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      side: const BorderSide(color: AppColors.border),
    );

    return Material(
      color: AppColors.agendaRow,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        splashColor: color.withValues(alpha: 0.14),
        highlightColor: color.withValues(alpha: 0.06),
        child: SizedBox(
          height: AppDimensions.settingRowHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                // ── Icon box ──────────────────────────────────
                Container(
                  width: AppDimensions.settingIconBoxSize,
                  height: AppDimensions.settingIconBoxSize,
                  decoration: BoxDecoration(
                    color: AppColors.popupField,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),

                const SizedBox(width: AppDimensions.spaceSm + 4),

                // ── Label ──────────────────────────────────────
                Expanded(
                  child: Text(label, style: AppTextStyles.settingLabel),
                ),

                // ── Optional trailing ──────────────────────────
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
