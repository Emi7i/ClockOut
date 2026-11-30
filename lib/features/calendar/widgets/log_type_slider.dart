import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/color_utils.dart';
import '../../../domain/entities/log_entry.dart';

/// The thumb only rests on the three keypoints: a tap slides it there, a drag
/// moves it to the segment under the finger.
class LogTypeSlider extends StatelessWidget {
  final LogType selected;
  final ValueChanged<LogType> onChanged;

  const LogTypeSlider({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const double width = 169;
  static const double height = 25;

  static const double _thumbFraction = 58 / 167;

  static const Map<LogType, String> _labels = {
    LogType.normal: 'Normal',
    LogType.remote: 'Remote',
    LogType.vacation: 'Vacation',
  };

  static const Duration _slide = Duration(milliseconds: 250);

  void _onDrag(double dx) {
    final index = (dx / width * LogType.values.length)
        .floor()
        .clamp(0, LogType.values.length - 1);
    final type = LogType.values[index];
    if (type != selected) onChanged(type);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final palette = AppPalette.of(context);
    // On the white look the chosen label turns dark on a pale accent thumb; the
    // dark look keeps every label white.
    final onThumb = palette.isLight &&
            ThemeData.estimateBrightnessForColor(accent) != Brightness.light
        ? AppColors.textPrimary
        : palette.text;

    return GestureDetector(
      onHorizontalDragUpdate: (d) => _onDrag(d.localPosition.dx),
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: palette.field,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: _slide,
              curve: Curves.easeInOut,
              alignment: Alignment(selected.index - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: _thumbFraction,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [accent, accent.darken(0.5)],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final type in LogType.values)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(type),
                      child: Center(
                        child: Text(
                          _labels[type]!,
                          style: AppTextStyles.popupLabel.copyWith(
                            color: type == selected ? onThumb : palette.text,
                          ),
                        ),
                      ),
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
