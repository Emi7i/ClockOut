import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// The colours of the Calendar and Settings screens, which have a Light and a
/// Dark look. The home scene never reads it.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final bool isLight;

  final Color screen;

  final Color header;

  final Color row;

  final Color card;

  final Color field;

  final Color cancel;

  final Color border;

  final Color text;
  final Color textSoft;
  final Color detail;
  final Color muted;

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

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      other is AppPalette && t >= 0.5 ? other : this;
}
