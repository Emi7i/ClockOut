import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const Color background = Color(0xFF1E1E1E);

  static const Color skyTop = Color(0xFF000000);
  static const Color skyBottom = Color(0xFF05071C);

  static const Color startCardFill = Color(0x14FFFFFF);
  static const Color startCardBorder = Color(0xFF404040);

  static const Color selectionRing = Color(0x80FFFFFF);

  static const Color shiftMuted = Color(0xFFBFBFBF);

  static const Color navBar = Color(0xFF343A40);
  static const Color surface = Color(0xFF343A40);

  static const Color accent = Color(0xFFC8F000);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFCCCCCC);
  static const Color textMuted = Color(0xFF888888);

  static const Color positive = Color(0xFFC8F000);
  static const Color negative = Color(0xFFE06060);

  static const Color border = Color(0xFF3A3A3A);
  static const Color borderDashed = Color(0xFF888888);

  static const Color calendarBackground = Color(0xFF1C1C1D);
  static const Color agendaHeader = Color(0xFF1E1E1E);
  static const Color agendaRow = Color(0xFF000000);
  static const Color calendarText = Color(0xFFEDEDED);
  static const Color calendarTextSecondary = Color(0xFFBCBCBC);

  // The colours drawn in the cats (assets/cats), reused wherever the app marks
  // that kind of day.
  static const Color bonusGreen = Color(0xFF2AB26E);
  static const Color vacationPink = Color(0xFFB22A7C);
  static const Color remotePurple = Color(0xFF70017A);
  static const Color workerBlue = Color(0xFF00BCD1);
  static const Color lateRed = Color(0xFFFF0004);

  // Glass buttons: the neutral parts. What glows takes the user's accent.
  static const Color glassTop = Color(0xFF263747);
  static const Color glassUpper = Color(0xFF101B29);
  static const Color glassLower = Color(0xFF050C16);
  static const Color glassShadow = Color(0xFF020611);
  static const Color glassBevel = Color(0xFFB1D7F0);
  static const Color glassShine = Color(0xFFE7F2FF);

  // The switched-off glass.
  static const Color graphiteTop = Color(0xFF1F2226);
  static const Color graphiteMid = Color(0xFF0D1013);
  static const Color graphiteBottom = Color(0xFF121417);
  static const Color graphiteEdge = Color(0xFFE5EFF4);
  static const Color graphiteBevel = Color(0xFFC4CDD1);
  static const Color graphiteShine = Color(0xFFE2ECF1);
  static const Color graphiteShadow = Color(0xFF060606);
  static const Color glassIconOff = Color(0xFF8A949E);

  /// The icon box inside a setting card and the screen behind it are
  /// [calendarBackground].
  static const Color settingCard = Color(0xFF161616);
  static const Color settingSection = Color(0xFFC2C2C2);
  static const Color settingSectionLine = Color(0xFFFFFFFF);

  static const Color popupField = Color(0xFF3B3B3B);
  static const Color popupCancel = Color(0xFF2F2F31);

  static const Color toggleOff = Colors.transparent;
}
