import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/constants/constants.dart';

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
        // The base theme's text is white, so stock widgets (the date pickers)
        // would show white on white.
        textTheme: base.textTheme
            .apply(bodyColor: palette.text, displayColor: palette.text),
        primaryTextTheme: base.primaryTextTheme
            .apply(bodyColor: palette.text, displayColor: palette.text),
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
