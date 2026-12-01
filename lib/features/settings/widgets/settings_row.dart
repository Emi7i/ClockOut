import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accentColor;

  final Widget? trailing;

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

                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingLabel.copyWith(
                        fontSize: 20 * s, color: palette.text),
                  ),
                ),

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
