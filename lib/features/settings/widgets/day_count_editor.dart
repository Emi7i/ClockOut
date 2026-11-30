import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  DAY COUNT EDITOR
///  The inside of the "Vacation days per year" and "Remote days per week"
///  dialogs: a number of days in big accent type, a − and a + button for exact
///  changes and a slider for big ones. It stops at [min] and [max] (the
///  buttons dim there).
///
///  Parameters:
///    [initial]    – the number of days now
///    [min], [max] – the limits (inclusive)
///    [onChanged]  – the chosen number of days, every time it changes
///    [note]       – an optional small line under the slider
/// ─────────────────────────────────────────────────────────────
class DayCountEditor extends StatefulWidget {
  final int initial;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String? note;

  const DayCountEditor({
    super.key,
    required this.initial,
    required this.min,
    required this.max,
    required this.onChanged,
    this.note,
  });

  /// "22 days", "1 day".
  static String label(int days) => days == 1 ? '1 day' : '$days days';

  @override
  State<DayCountEditor> createState() => _DayCountEditorState();
}

class _DayCountEditorState extends State<DayCountEditor> {
  late int _days = widget.initial.clamp(widget.min, widget.max);

  void _set(int days) {
    final next = days.clamp(widget.min, widget.max);
    if (next == _days) return;
    setState(() => _days = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final note = widget.note;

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
                onTap: _days > widget.min ? () => _set(_days - 1) : null,
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              // Fixed room, so the buttons do not move as the number changes.
              SizedBox(
                width: 120,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DayCountEditor.label(_days),
                    maxLines: 1,
                    style: AppTextStyles.readoutValue.copyWith(color: accent),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              _StepButton(
                icon: Icons.add_rounded,
                label: 'One day more',
                onTap: _days < widget.max ? () => _set(_days + 1) : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        Slider(
          value: _days.toDouble(),
          min: widget.min.toDouble(),
          max: widget.max.toDouble(),
          divisions: widget.max - widget.min,
          activeColor: accent,
          inactiveColor: AppPalette.of(context).field,
          onChanged: (value) => _set(value.round()),
        ),
        if (note != null) ...[
          const SizedBox(height: AppDimensions.spaceXs),
          Text(
            note,
            textAlign: TextAlign.center,
            style: AppTextStyles.agendaEventDetail
                .copyWith(color: AppPalette.of(context).detail),
          ),
        ],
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
            color: AppPalette.of(context).field,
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
