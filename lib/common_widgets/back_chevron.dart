import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';

/// The "<" of Settings and Calendar. Typed as text so it shares the titles'
/// font; the tap area is at least 48 dp.
class BackChevron extends StatelessWidget {
  final VoidCallback onTap;
  final double fontSize;

  const BackChevron({super.key, required this.onTap, required this.fontSize});

  // Iceland draws its "<" low, so it is lifted to read as one line with the
  // title.
  static const double _liftPerFontSize = 4.6 / 40;

  @override
  Widget build(BuildContext context) {
    final tap = math.max(48.0, fontSize);

    return SizedBox(
      width: tap,
      height: tap,
      child: Semantics(
        label: 'Back',
        button: true,
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Transform.translate(
              offset: Offset(0, -_liftPerFontSize * fontSize),
              child: Text(
                '<',
                style: AppTextStyles.settingsTitle.copyWith(
                    fontSize: fontSize, color: AppPalette.of(context).text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
