import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import 'add_log_launcher.dart';

/// The last thing in the agenda: scrolling stops here. It is as tall as the
/// floating Add button reaches, so the last day's edit pen scrolls clear of it.
class EndOfMonth extends StatelessWidget {
  const EndOfMonth({super.key});

  static const _lightArt = 'assets/ui/end_of_month.png';
  static const _darkArt = 'assets/ui/end_of_month_dark.png';

  static const double _artWidth = 220;
  static const double _gapToButton = 8;

  @override
  Widget build(BuildContext context) {
    final light = AppPalette.of(context).isLight;

    return SizedBox(
      height: AddLogLauncher.clearance,
      child: Padding(
        // Same on both sides, so the art stays centered and narrows on small
        // phones instead of running under the Add button.
        padding: const EdgeInsets.symmetric(
          horizontal: AddLogLauncher.sideClearance + _gapToButton,
        ),
        child: Center(
          child: Image.asset(
            light ? _lightArt : _darkArt,
            width: _artWidth,
            semanticLabel: 'End of month',
          ),
        ),
      ),
    );
  }
}
