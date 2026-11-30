import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  VACATION DAYS EDITOR
///  The inside of the "Vacation days per year" dialog: the number of days in
///  big accent type, a − and a + button for exact changes and a slider for big
///  ones. It stops at `AppConstants.minAnnualVacationDays` and
///  `maxAnnualVacationDays` (the buttons dim there).
///
///  Parameters:
///    [initial]    – the allowance now
///    [onChanged]  – the chosen number of days, every time it changes
/// ─────────────────────────────────────────────────────────────
class VacationDaysEditor extends StatefulWidget {
  final int initial;
  final ValueChanged<int> onChanged;

  const VacationDaysEditor({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  /// "22 days", "1 day".
  static String label(int days) => days == 1 ? '1 day' : '$days days';

  @override
  State<VacationDaysEditor> createState() => _VacationDaysEditorState();
}

class _VacationDaysEditorState extends State<VacationDaysEditor> {
  static const int _min = AppConstants.minAnnualVacationDays;
  static const int _max = AppConstants.maxAnnualVacationDays;

  late int _days = widget.initial.clamp(_min, _max);

  void _set(int days) {
    final next = days.clamp(_min, _max);
    if (next == _days) return;
    setState(() => _days = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Scaled down on a very narrow dialog (the row is 240 wide) instead of
        // overflowing it.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: Icons.remove_rounded,
                label: 'One day less',
                onTap: _days > _min ? () => _set(_days - 1) : null,
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              // Fixed room, so the buttons do not move as the number changes.
              SizedBox(
                width: 120,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    VacationDaysEditor.label(_days),
                    maxLines: 1,
                    style: AppTextStyles.readoutValue.copyWith(color: accent),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              _StepButton(
                icon: Icons.add_rounded,
                label: 'One day more',
                onTap: _days < _max ? () => _set(_days + 1) : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        Slider(
          value: _days.toDouble(),
          min: _min.toDouble(),
          max: _max.toDouble(),
          divisions: _max - _min,
          activeColor: accent,
          inactiveColor: AppColors.popupField,
          onChanged: (value) => _set(value.round()),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        const Text(
          'Counted from January 1. each year',
          textAlign: TextAlign.center,
          style: AppTextStyles.agendaEventDetail,
        ),
      ],
    );
  }
}

/// A round − / + button; dim and inert when [onTap] is null (at the limit).
class _StepButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onTap != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Material(
            color: AppColors.popupField,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Icon(icon, color: accent, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}
