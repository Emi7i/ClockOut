import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

class SettingsSectionHeader extends StatelessWidget {
  final String name;
  final double scale;

  const SettingsSectionHeader({
    super.key,
    required this.name,
    this.scale = 1,
  });

  static const double _textBand = 21;
  static const double _lineThickness = 1;

  @override
  Widget build(BuildContext context) {
    final s = scale;
    final palette = AppPalette.of(context);

    return SizedBox(
      height: AppDimensions.settingSectionHeight * s,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _textBand * s,
            // Iceland's line is taller than the band, and a Text in a shorter
            // box CLIPS itself: give it all the height it wants and only centre
            // it on the band.
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Text(
                '> $name',
                maxLines: 1,
                style: AppTextStyles.settingsSection
                    .copyWith(fontSize: 24 * s, color: palette.section),
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            height: _lineThickness,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    palette.sectionLine,
                    palette.sectionLine.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
