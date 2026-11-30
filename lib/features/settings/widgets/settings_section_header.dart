import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SETTINGS SECTION HEADER (the "> ui" strip of the Figma Settings mock)
///  The section's name in grey Iceland, with a thin white line under it that
///  fades out to the right. The line is a gradient drawn here (no image), under
///  the text in a column so it can never reach up over it.
///
///  Sizes are the mock's design px; [scale] is the screen's width over
///  [AppDimensions.settingsDesignWidth].
/// ─────────────────────────────────────────────────────────────
class SettingsSectionHeader extends StatelessWidget {
  /// The name without the leading "> ", e.g. `ui`.
  final String name;
  final double scale;

  const SettingsSectionHeader({
    super.key,
    required this.name,
    this.scale = 1,
  });

  // Figma: the text is centred in a 21 px band at the top of the heading's
  // 32 px box; the line is the last pixel of the box.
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
            // Iceland's line is taller than the band. A Text squeezed into a
            // box shorter than its line CLIPS itself (it cut the names in
            // half), so the text gets all the height it wants and is only
            // centred on the band.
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
          // A line (white on the dark look, black on the light one) that fades to
          // fully clear on the right.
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
