import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/duration_formatter.dart';

/// ─────────────────────────────────────────────────────────────
///  BANK BALANCE EDITOR
///  The inside of the "Adjust bonus balance" dialog: the balance the user WANTS
///  (not a change to the current one), typed as a sign, hours and minutes.
///
///  Minutes are not limited to 59: 2 hours 90 minutes is 3 hours 30 minutes,
///  and the preview says so. An empty field counts as 0.
///
///  Parameters:
///    [current]    – the balance now; prefills the fields
///    [onChanged]  – the wanted balance, every time it changes
/// ─────────────────────────────────────────────────────────────
class BankBalanceEditor extends StatefulWidget {
  final Duration current;
  final ValueChanged<Duration> onChanged;

  const BankBalanceEditor({
    super.key,
    required this.current,
    required this.onChanged,
  });

  @override
  State<BankBalanceEditor> createState() => _BankBalanceEditorState();
}

class _BankBalanceEditorState extends State<BankBalanceEditor> {
  late bool _overdrawn;
  late final TextEditingController _hours;
  late final TextEditingController _minutes;

  @override
  void initState() {
    super.initState();
    final total = widget.current.abs().inMinutes;
    _overdrawn = widget.current.isNegative && total > 0;
    _hours = TextEditingController(text: '${total ~/ 60}');
    _minutes = TextEditingController(text: '${total % 60}');
  }

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Duration get _wanted {
    final minutes = (int.tryParse(_hours.text) ?? 0) * 60 +
        (int.tryParse(_minutes.text) ?? 0);
    return Duration(minutes: _overdrawn ? -minutes : minutes);
  }

  void _changed() {
    setState(() {});
    widget.onChanged(_wanted);
  }

  void _setOverdrawn(bool value) {
    if (_overdrawn == value) return;
    _overdrawn = value;
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── What the balance will be ───────────────────────
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            DurationFormatter.balance(_wanted),
            maxLines: 1,
            style: AppTextStyles.readoutValue.copyWith(color: accent),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        Text(
          'Now: ${DurationFormatter.balance(widget.current)}',
          textAlign: TextAlign.center,
          style: AppTextStyles.agendaEventDetail
              .copyWith(color: AppPalette.of(context).detail),
        ),
        const SizedBox(height: AppDimensions.spaceMd),

        // ── Bonus / overdrawn ──────────────────────────────
        Row(
          children: [
            Expanded(
              child: _Segment(
                label: 'Bonus',
                selected: !_overdrawn,
                onTap: () => _setOverdrawn(false),
              ),
            ),
            const SizedBox(width: AppDimensions.spaceXs),
            Expanded(
              child: _Segment(
                label: 'Overdrawn',
                selected: _overdrawn,
                onTap: () => _setOverdrawn(true),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceSm),

        // ── Hours and minutes ──────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _NumberField(
                label: 'Hours',
                controller: _hours,
                maxLength: 4,
                onChanged: _changed,
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSm),
            Expanded(
              child: _NumberField(
                label: 'Minutes',
                controller: _minutes,
                maxLength: 3,
                onChanged: _changed,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One half of the Bonus / Overdrawn switch.
class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);
    final fill = selected ? accent : palette.field;
    // Dark text on a pale accent, white on a dark one.
    final onFill = !selected
        ? palette.detail
        : ThemeData.estimateBrightnessForColor(accent) == Brightness.light
            ? AppColors.background
            : AppColors.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        height: 36,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.dialogButton.copyWith(color: onFill),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small label over a digits-only box (the popup's field look).
class _NumberField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLength;
  final VoidCallback onChanged;

  const _NumberField({
    required this.label,
    required this.controller,
    required this.maxLength,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.agendaEventDetail.copyWith(color: palette.detail),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          cursorColor: accent,
          style: AppTextStyles.agendaEventTitle.copyWith(color: palette.text),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(maxLength),
          ],
          // A tap selects the whole number, so typing replaces it.
          onTap: () => controller.selection =
              TextSelection(baseOffset: 0, extentOffset: controller.text.length),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: palette.field,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: border(Colors.transparent),
            enabledBorder: border(Colors.transparent),
            focusedBorder: border(accent),
          ),
        ),
      ],
    );
  }
}
