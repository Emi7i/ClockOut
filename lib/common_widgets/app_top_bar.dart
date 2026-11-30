import 'package:material_ui/material_ui.dart';
import '../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  APP TOP BAR
///  Gear icon (left) + time string (right).
///  Used on the Logs screen. (The home scene has its own: [GlassTopBar].)
///
///  Parameters:
///    [timeLabel]      – formatted time string, e.g. "8:55 am"
///    [onSettingsTap]  – opens the Settings screen
///    [trailing]       – optional widget placed on the far right
///                       (e.g. the "change" chip on Logs screen)
/// ─────────────────────────────────────────────────────────────
class AppTopBar extends StatelessWidget {
  final String timeLabel;
  final VoidCallback onSettingsTap;
  final Widget? trailing;

  /// When set, a calendar icon is shown on the right (unless [trailing]
  /// is provided) that calls this on tap.
  final VoidCallback? onCalendarTap;

  const AppTopBar({
    super.key,
    required this.timeLabel,
    required this.onSettingsTap,
    this.trailing,
    this.onCalendarTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPaddingH,
        vertical: AppDimensions.screenPaddingV,
      ),
      child: Row(
        children: [
          // ── Settings gear ──────────────────────────────
          GestureDetector(
            onTap: onSettingsTap,
            child: Icon(
              Icons.settings, // ← swap icon here
              color: Theme.of(context).colorScheme.primary,
              size: 28,
              semanticLabel: 'Settings',
            ),
          ),

          const Spacer(),

          // ── Time display ───────────────────────────────
          Text(timeLabel, style: AppTextStyles.timeDisplay),

          const Spacer(),

          // ── Optional trailing widget ───────────────────
          if (trailing != null)
            trailing!
          else if (onCalendarTap != null)
            GestureDetector(
              onTap: onCalendarTap,
              child: Icon(
                Icons.calendar_month_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 28,
                semanticLabel: 'Calendar',
              ),
            )
          else
            const SizedBox(width: 28), // mirror gear width for centering
        ],
      ),
    );
  }
}
