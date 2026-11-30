import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS ROW (a "setting item" card of the Figma Settings mock)
///  A dark rounded card: the setting's icon in a small box on the left, its
///  name, and an optional trailing widget on the right.
///  Add a new settings entry by adding a [SettingsRow] under a section in
///  SettingsScreen — no other changes needed.
///
///  Sizes are the mock's design px (369-wide frame); [scale] is the screen's
///  width over that, so the card looks the same on every phone.
/// ─────────────────────────────────────────────────────────────
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accentColor;

  /// Optional widget on the far right (e.g. "12h" / "+15" label).
  final Widget? trailing;

  /// The screen's width over [AppDimensions.settingsDesignWidth].
  final double scale;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentColor,
    this.trailing,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final color = accentColor ?? Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);
    final radius = BorderRadius.circular(AppDimensions.settingCardRadius * s);
    final shape = RoundedRectangleBorder(borderRadius: radius);

    return Material(
      color: palette.card,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        splashColor: color.withValues(alpha: 0.14),
        highlightColor: color.withValues(alpha: 0.06),
        child: SizedBox(
          height: AppDimensions.settingRowHeight * s,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 11 * s),
            child: Row(
              children: [
                // ── Icon box ──────────────────────────────────
                Container(
                  width: AppDimensions.settingIconBoxWidth * s,
                  height: AppDimensions.settingIconBoxHeight * s,
                  decoration: BoxDecoration(
                    color: palette.screen,
                    borderRadius: radius,
                  ),
                  child: Icon(icon, color: color, size: 24 * s),
                ),

                SizedBox(width: 12 * s),

                // ── Label ──────────────────────────────────────
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingLabel.copyWith(
                        fontSize: 20 * s, color: palette.text),
                  ),
                ),

                // ── Optional trailing ──────────────────────────
                if (trailing != null)
                  Padding(
                    padding: EdgeInsets.only(left: 8 * s),
                    child: trailing,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
