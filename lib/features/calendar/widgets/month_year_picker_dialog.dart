import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';

/// Returns the first day of the chosen month, or null if dismissed.
Future<DateTime?> showMonthYearPicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime today,
  DateTime? first,
  DateTime? last,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => MonthYearPickerDialog(
      initial: initial,
      today: today,
      first: first ?? DateTime(2000),
      last: last ?? DateTime(2100, 12),
    ),
  );
}

class MonthYearPickerDialog extends StatefulWidget {
  final DateTime initial;
  final DateTime today;
  final DateTime first;
  final DateTime last;

  const MonthYearPickerDialog({
    super.key,
    required this.initial,
    required this.today,
    required this.first,
    required this.last,
  });

  static const prevYearKey = ValueKey('month-picker-prev-year');
  static const nextYearKey = ValueKey('month-picker-next-year');
  static const yearKey = ValueKey('month-picker-year');
  static ValueKey<int> monthKey(int month) => ValueKey(month);

  static const double _width = 300;
  static const double _monthRowHeight = 48;
  static const double _yearListHeight = 4 * _monthRowHeight;

  @override
  State<MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<MonthYearPickerDialog> {
  late int _year = widget.initial.year;
  bool _choosingYear = false;

  bool _enabled(int month) {
    final start = DateTime(_year, month);
    return !start.isBefore(DateTime(widget.first.year, widget.first.month)) &&
        !start.isAfter(DateTime(widget.last.year, widget.last.month));
  }

  void _shiftYear(int delta) => setState(() => _year += delta);

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);

    return Dialog(
      backgroundColor: palette.screen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: SizedBox(
        width: MonthYearPickerDialog._width,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _yearRow(accent, palette),
              const SizedBox(height: 4),
              _choosingYear ? _yearList(accent, palette) : _months(accent, palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _yearRow(Color accent, AppPalette palette) {
    final canGoBack = _year > widget.first.year;
    final canGoForward = _year < widget.last.year;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          key: MonthYearPickerDialog.prevYearKey,
          onPressed: canGoBack && !_choosingYear ? () => _shiftYear(-1) : null,
          icon: Icon(Icons.chevron_left, color: palette.textSoft),
        ),
        InkWell(
          key: MonthYearPickerDialog.yearKey,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          onTap: () => setState(() => _choosingYear = !_choosingYear),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              '$_year',
              style: AppTextStyles.calendarTitle.copyWith(color: accent),
            ),
          ),
        ),
        IconButton(
          key: MonthYearPickerDialog.nextYearKey,
          onPressed:
              canGoForward && !_choosingYear ? () => _shiftYear(1) : null,
          icon: Icon(Icons.chevron_right, color: palette.textSoft),
        ),
      ],
    );
  }

  Widget _months(Color accent, AppPalette palette) {
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          SizedBox(
            height: MonthYearPickerDialog._monthRowHeight,
            child: Row(
              children: [
                for (var col = 0; col < 3; col++)
                  Expanded(child: _monthCell(row * 3 + col + 1, accent, palette)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _monthCell(int month, Color accent, AppPalette palette) {
    final enabled = _enabled(month);
    final selected =
        _year == widget.initial.year && month == widget.initial.month;
    final isToday =
        _year == widget.today.year && month == widget.today.month;

    return Padding(
      padding: const EdgeInsets.all(3),
      child: InkWell(
        key: MonthYearPickerDialog.monthKey(month),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        onTap: enabled
            ? () => Navigator.of(context).pop(DateTime(_year, month))
            : null,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? accent : null,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: isToday && !selected
                ? Border.all(color: accent, width: 1.2)
                : null,
          ),
          child: Text(
            DateFormatter.monthsShort[month - 1],
            style: AppTextStyles.calendarDay.copyWith(
              color: selected
                  ? AppColors.background
                  : enabled
                      ? palette.textSoft
                      : palette.muted,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _yearList(Color accent, AppPalette palette) {
    final theme = Theme.of(context);

    return SizedBox(
      height: MonthYearPickerDialog._yearListHeight,
      child: Theme(
        data: theme.copyWith(
          datePickerTheme: DatePickerThemeData(
            yearStyle: AppTextStyles.calendarDay,
            yearForegroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.background
                  : palette.textSoft,
            ),
            yearBackgroundColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.selected) ? accent : null,
            ),
          ),
        ),
        child: YearPicker(
          firstDate: widget.first,
          lastDate: widget.last,
          selectedDate: DateTime(_year),
          currentDate: widget.today,
          onChanged: (picked) => setState(() {
            _year = picked.year;
            _choosingYear = false;
          }),
        ),
      ),
    );
  }
}
