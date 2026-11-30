import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

/// ─────────────────────────────────────────────────────────────
///  APP TEXT STYLES
///  All typography in one place.
///  To swap fonts: change [_font] / [_titleFont] and update pubspec.yaml.
/// ─────────────────────────────────────────────────────────────
abstract final class AppTextStyles {
  /// ← swap font family here
  static const String _font = 'Roboto';

  /// Display font for titles and big text (e.g. the calendar's month/year).
  static const String _titleFont = 'Iceland';

  // ── Home scene (redesign) ─────────────────────────────────
  /// "Start Shift" on the Day card.
  static const TextStyle startShift = TextStyle(
    fontFamily: _titleFont,
    fontSize: 48,
    height: 1.2,
    letterSpacing: 0.48,
    color: Color(0xFFFFFFFF),
  );

  /// The caption curved above the dashed ring ("Feeding cats ..."). Figma:
  /// Iceland 16, white, no letter spacing; made 2 bigger (design px; scaled,
  /// and sized by `ShiftCaption.fontSize`, where it is used).
  static const TextStyle shiftCaption = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 18,
    color: Color(0xFFFFFFFF),
  );

  /// The label on the big glass sign once a shift runs ("Stop alarm", "End
  /// shift"). Figma: Iceland 48, tracking 0.48; its two lines of "Stop alarm"
  /// are 45 px apart (height 0.9375), tighter than Flutter's own line height
  /// for this font (design px; scaled where it is used).
  static const TextStyle shiftSign = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 48,
    height: 0.9375,
    letterSpacing: 0.48,
    color: Color(0xFFFFFFFF),
  );

  /// The big countdown figures ("1 hour 31 min", "30 min 15sec"): Iceland 40.
  static const TextStyle shiftTimer = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 40,
    color: Color(0xFFFFFFFF),
  );

  /// The small lines of the running-shift screen ("remaining", "Next alarm
  /// in", "Shift started at …"): Iceland 16.
  static const TextStyle shiftSmall = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 16,
    color: Color(0xFFFFFFFF),
  );

  /// Label of the small glass buttons on the running-shift screen.
  static const TextStyle pillLabel = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Color(0xFFFFFFFF),
  );

  /// The time on the clock button of the top bar. Figma: Iceland 24 (design px;
  /// scaled where it is used). The colour is the user's accent, set there.
  static const TextStyle glassClock = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 24,
    color: Color(0xFFFFFFFF),
  );

  /// The label beside the swipe hint's chevrons. Figma: Iceland 16, white at
  /// 62 %, rounded to 60 % (design px; scaled where it is used).
  static const TextStyle swipeHint = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 16,
    color: Color(0x99FFFFFF),
  );

  /// Short label under a Night body (Vacation / Remote / Bonus).
  static const TextStyle trackLabel = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: Color(0xCCFFFFFF),
  );

  /// The Night stat text (Figma "Home – Night"): Iceland 32, white, line
  /// height 117.61 %. Design px, scaled where it is used. The number lines
  /// take their own colour.
  static const TextStyle statTitle = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 32,
    height: 1.1761,
    color: Color(0xFFFFFFFF),
  );

  /// Small caps title of the Night readout (the selected body's name).
  static const TextStyle readoutTitle = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.4,
    color: Color(0xB3FFFFFF),
  );

  /// The Night readout's value, e.g. "14 of 22 left" (same face as Start Shift).
  static const TextStyle readoutValue = TextStyle(
    decoration: TextDecoration.none,
    fontFamily: _titleFont,
    fontSize: 26,
    height: 1.2,
    letterSpacing: 0.3,
    color: Color(0xFFFFFFFF),
  );

  // ── Calendar (redesign) ───────────────────────────────────
  /// Month and year. Iceland only ships a regular weight.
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

  // ── Add log popup ─────────────────────────────────────────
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

  // ── Display ───────────────────────────────────────────────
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

  // ── Oval button label ─────────────────────────────────────
  static const TextStyle ovalButton = TextStyle(
    fontFamily: _font,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ── Body ──────────────────────────────────────────────────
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

  // ── Labels ────────────────────────────────────────────────
  static const TextStyle label = TextStyle(
    fontFamily: _font,
    fontSize: 24,
    color: AppColors.textSecondary,
  );

  // ── Log list ──────────────────────────────────────────────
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

  // ── Settings (Figma "Settings screen mock") ────
  // Design px at the mock's 369-wide frame; the screen scales them by its width.
  /// "Settings" at the top of the screen. Figma: Iceland 40, white.
  static const TextStyle settingsTitle = TextStyle(
    fontFamily: _titleFont,
    fontSize: 40,
    color: AppColors.textPrimary,
  );

  /// A section heading ("> ui"). Figma: Iceland 24, #C2C2C2.
  static const TextStyle settingsSection = TextStyle(
    fontFamily: _titleFont,
    fontSize: 24,
    color: AppColors.settingSection,
  );

  /// A Settings card's name. Figma: Iceland 20, white.
  static const TextStyle settingLabel = TextStyle(
    fontFamily: _titleFont,
    fontSize: 20,
    color: AppColors.textPrimary,
  );

  /// The value at the right of a Settings card ("12h", "+ 15m"); its colour is
  /// the user's accent, set where it is used. Not in the mock: Iceland like the
  /// label beside it.
  static const TextStyle settingValue = TextStyle(
    fontFamily: _titleFont,
    fontSize: 20,
    color: AppColors.textSecondary,
  );

  /// Buttons of the Settings dialogs (Cancel / Save / Set / Delete).
  static const TextStyle dialogButton = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // ── Donut chart ───────────────────────────────────────────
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

  // ── Buttons ───────────────────────────────────────────────
  static const TextStyle destructiveButton = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.negative,
  );

}
