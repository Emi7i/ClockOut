import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// ─────────────────────────────────────────────────────────────
///  APP PALETTE
///  The colours of the screens that have a Light and a Dark look: the Calendar
///  and Settings (and their popups and dialogs). The user picks the look in
///  Settings → "Theme".
///
///  [dark] is the app's own look (it is exactly the `AppColors` those screens
///  always used); [light] is a white screen with black text. A screen reads the
///  palette with [AppPalette.of]; with none above it, that is [dark]. The home
///  scene never reads it, so it looks the same whatever the user picked.
///
///  The user's accent colour is not here: it is
///  `Theme.of(context).colorScheme.primary` in both looks.
/// ─────────────────────────────────────────────────────────────
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Which look this is (picks the light cat art, for one).
  final bool isLight;

  /// The screen behind everything, and the popups that sit on it.
  final Color screen;

  /// The strip over each day of the agenda.
  final Color header;

  /// An agenda row.
  final Color row;

  /// A Settings card.
  final Color card;

  /// A field, a slider track, a switch track.
  final Color field;

  /// The grey "Cancel" button.
  final Color cancel;

  /// Hairlines.
  final Color border;

  /// Main text, a little softer text (calendar numbers, the day strips), the
  /// quieter detail lines, and the faintest text.
  final Color text;
  final Color textSoft;
  final Color detail;
  final Color muted;

  /// The Settings section names, and where the line under them starts (it
  /// fades to nothing).
  final Color section;
  final Color sectionLine;

  const AppPalette({
    required this.isLight,
    required this.screen,
    required this.header,
    required this.row,
    required this.card,
    required this.field,
    required this.cancel,
    required this.border,
    required this.text,
    required this.textSoft,
    required this.detail,
    required this.muted,
    required this.section,
    required this.sectionLine,
  });

  /// The look the app has always had.
  static const AppPalette dark = AppPalette(
    isLight: false,
    screen: AppColors.calendarBackground,
    header: AppColors.agendaHeader,
    row: AppColors.agendaRow,
    card: AppColors.settingCard,
    field: AppColors.popupField,
    cancel: AppColors.popupCancel,
    border: AppColors.border,
    text: AppColors.textPrimary,
    textSoft: AppColors.calendarText,
    detail: AppColors.calendarTextSecondary,
    muted: AppColors.textMuted,
    section: AppColors.settingSection,
    sectionLine: AppColors.settingSectionLine,
  );

  /// A white screen with black text.
  static const AppPalette light = AppPalette(
    isLight: true,
    screen: Color(0xFFFFFFFF),
    header: Color(0xFFF0F0F0),
    row: Color(0xFFF7F7F7),
    card: Color(0xFFF3F3F3),
    field: Color(0xFFE4E4E4),
    cancel: Color(0xFFDCDCDC),
    border: Color(0xFFD6D6D6),
    text: Color(0xFF000000),
    textSoft: Color(0xFF111111),
    detail: Color(0xFF555555),
    muted: Color(0xFF777777),
    section: Color(0xFF555555),
    sectionLine: Color(0xFF000000),
  );

  /// The palette in effect here: the one a screen's theme carries, or [dark].
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      other is AppPalette && t >= 0.5 ? other : this;
}
