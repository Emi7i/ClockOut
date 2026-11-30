import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SCREEN THEME
///  Gives one screen (and the popups and dialogs it opens) its Light or Dark
///  look: with [light] true, the screen below gets the white-and-black
///  [AppPalette.light] and a light Material theme (so date and time pickers
///  match); otherwise it is returned untouched, because dark is the app's own
///  theme.
///
///  Wrap only the screens that have both looks (Calendar, Settings); the home
///  scene is never wrapped. The user's accent colour is kept.
/// ─────────────────────────────────────────────────────────────
class ScreenTheme extends StatelessWidget {
  final bool light;
  final Widget child;

  const ScreenTheme({super.key, required this.light, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!light) return child;

    final base = Theme.of(context);
    final accent = base.colorScheme.primary;
    final palette = AppPalette.light;

    return Theme(
      data: base.copyWith(
        brightness: Brightness.light,
        scaffoldBackgroundColor: palette.screen,
        colorScheme: ColorScheme.light(
          primary: accent,
          secondary: accent,
          surface: palette.screen,
        ),
        extensions: [palette],
      ),
      // Dark status-bar icons, or they vanish on the white screen.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: child,
      ),
    );
  }
}
