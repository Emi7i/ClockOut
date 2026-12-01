import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

abstract final class AppTextStyles {
  static const String _font = 'Roboto';

  static const String _titleFont = 'Iceland';

  static const TextStyle startShift = TextStyle(
    fontFamily: _titleFont,
    fontSize: 48,
    height: 1.2,
    letterSpacing: 0.48,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle shiftCaption = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 18,
    color: Color(0xFFFFFFFF),
  );

  /// Tighter line height than Flutter's default for Iceland.
  static const TextStyle shiftSign = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 48,
    height: 0.9375,
    letterSpacing: 0.48,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle shiftTimer = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 40,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle shiftSmall = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 16,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle pillLabel = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Color(0xFFFFFFFF),
  );

  /// The colour is the user's accent, set where it is used.
  static const TextStyle glassClock = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 24,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle swipeHint = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 16,
    color: Color(0x99FFFFFF),
  );

  static const TextStyle trackLabel = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: Color(0xCCFFFFFF),
  );

  /// The number lines take their own colour.
  static const TextStyle statTitle = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 32,
    height: 1.1761,
    color: Color(0xFFFFFFFF),
  );

  static const TextStyle readoutTitle = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.4,
    color: Color(0xB3FFFFFF),
  );

  static const TextStyle readoutValue = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 26,
    height: 1.2,
    letterSpacing: 0.3,
    color: Color(0xFFFFFFFF),
  );

  /// Iceland only ships a regular weight.
  static const TextStyle calendarTitle = TextStyle(
    fontFamily: _titleFont,
    fontSize: 28,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle calendarWeekday = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.calendarTextSecondary,
  );

  static const TextStyle calendarDay = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.calendarText,
  );

  static const TextStyle popupTitle = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    color: AppColors.textPrimary,
  );

  static const TextStyle popupLabel = TextStyle(
    fontFamily: _font,
    fontSize: 10,
    color: AppColors.textPrimary,
  );

  static const TextStyle popupButton = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    color: AppColors.textPrimary,
  );

  static const TextStyle agendaHeader = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    color: AppColors.calendarText,
  );

  static const TextStyle agendaEmpty = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    color: AppColors.calendarText,
  );

  static const TextStyle agendaEventTitle = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    color: AppColors.textPrimary,
  );

  static const TextStyle agendaEventDetail = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    color: AppColors.calendarTextSecondary,
  );

  static const TextStyle timeDisplay = TextStyle(
    fontFamily: _font,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 1.2,
  );

  static const TextStyle screenTitle = TextStyle(
    fontFamily: _font,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle ovalButton = TextStyle(
    fontFamily: _font,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _font,
    fontSize: 26,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: _font,
    fontSize: 18,
    color: AppColors.textMuted,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _font,
    fontSize: 24,
    color: AppColors.textSecondary,
  );

  static const TextStyle logNeutral = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    color: AppColors.textSecondary,
  );

  static const TextStyle logPositive = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    color: AppColors.positive,
  );

  static const TextStyle logNegative = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    color: AppColors.negative,
  );

  static const TextStyle settingsTitle = TextStyle(
    fontFamily: _titleFont,
    fontSize: 40,
    color: AppColors.textPrimary,
  );

  static const TextStyle settingsSection = TextStyle(
    fontFamily: _titleFont,
    fontSize: 24,
    color: AppColors.settingSection,
  );

  static const TextStyle settingLabel = TextStyle(
    fontFamily: _titleFont,
    fontSize: 20,
    color: AppColors.textPrimary,
  );

  /// The colour is the user's accent, set where it is used.
  static const TextStyle settingValue = TextStyle(
    fontFamily: _titleFont,
    fontSize: 20,
    color: AppColors.textSecondary,
  );

  static const TextStyle dialogButton = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle donutPrimary = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    color: AppColors.textSecondary,
  );

  static const TextStyle donutSecondary = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    color: AppColors.textMuted,
  );

  static const TextStyle destructiveButton = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.negative,
  );
}
