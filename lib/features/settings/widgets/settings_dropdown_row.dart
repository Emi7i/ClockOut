import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import 'settings_row.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS DROPDOWN ROW
///  A [SettingsRow] card whose right-hand side is a dropdown: the current
///  choice and a small arrow. Tapping the card, or the choice itself, opens a
///  menu under it listing every option; picking one calls [onChanged] (the menu
///  never changes anything by itself, the caller shows the new value).
///
///  The menu is the same dark card as the Settings dialogs (accent hairline),
///  with the current choice in the accent colour.
///
///  Sizes are the mock's design px; [scale] is the screen's width over
///  [AppDimensions.settingsDesignWidth], as for [SettingsRow].
/// ─────────────────────────────────────────────────────────────
class SettingsDropdownRow<T> extends StatefulWidget {
  final IconData icon;
  final String label;

  /// The current choice. It should be one of [options].
  final T value;

  /// The choices, in the order the menu lists them, with the name each shows.
  final Map<T, String> options;

  final ValueChanged<T> onChanged;
  final Color? accentColor;
  final double scale;

  const SettingsDropdownRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.accentColor,
    this.scale = 1,
  });

  @override
  State<SettingsDropdownRow<T>> createState() => _SettingsDropdownRowState<T>();
}

class _SettingsDropdownRowState<T> extends State<SettingsDropdownRow<T>> {
  // Lets a tap anywhere on the card open the same menu as a tap on the choice.
  final _menu = GlobalKey<PopupMenuButtonState<T>>();

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    final color = widget.accentColor ?? Theme.of(context).colorScheme.primary;

    return SettingsRow(
      icon: widget.icon,
      label: widget.label,
      accentColor: color,
      scale: s,
      onTap: () => _menu.currentState?.showButtonMenu(),
      trailing: PopupMenuButton<T>(
        key: _menu,
        tooltip: widget.label,
        initialValue: widget.value,
        onSelected: widget.onChanged,
        position: PopupMenuPosition.under,
        color: AppColors.calendarBackground,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppDimensions.settingCardRadius * s),
          side: BorderSide(color: color),
        ),
        itemBuilder: (_) => [
          for (final option in widget.options.entries)
            PopupMenuItem<T>(
              value: option.key,
              child: Text(
                option.value,
                style: AppTextStyles.settingLabel.copyWith(
                  fontSize: 20 * s,
                  color: option.key == widget.value
                      ? color
                      : AppColors.textPrimary,
                ),
              ),
            ),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.options[widget.value] ?? '',
              style: AppTextStyles.settingValue
                  .copyWith(color: color, fontSize: 20 * s),
            ),
            Icon(Icons.arrow_drop_down_rounded, color: color, size: 24 * s),
          ],
        ),
      ),
    );
  }
}
