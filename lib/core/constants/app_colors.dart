import 'package:material_ui/material_ui.dart';

/// ─────────────────────────────────────────────────────────────
///  APP COLORS
///  Single source of truth for every color in the app.
///  To retheme: change values here — nothing else needs editing.
/// ─────────────────────────────────────────────────────────────
abstract final class AppColors {
  // ── Backgrounds ───────────────────────────────────────────
  /// Main screen background (near-black)
  static const Color background = Color(0xFF1E1E1E);

  // ── Home scene (Day / Night) ──────────────────────────────
  /// Top and bottom of the full-bleed sky gradient.
  static const Color skyTop = Color(0xFF000000);
  static const Color skyBottom = Color(0xFF05071C);

  /// Fill of the "Start Shift" card (glass over the sky).
  static const Color startCardFill = Color(0x14FFFFFF);
  static const Color startCardBorder = Color(0xFF404040);

  /// Subtle ring around the selected Night body.
  static const Color selectionRing = Color(0x80FFFFFF);

  /// The quieter line of the running-shift screen ("Shift started at …").
  static const Color shiftMuted = Color(0xFFBFBFBF);

  /// Bottom navigation bar background
  static const Color navBar = Color(0xFF343A40);

  /// Surface used for cards, list containers
  static const Color surface = Color(0xFF343A40);

  // ── Accent ────────────────────────────────────────────────
  /// Default accent before user settings load, or if the user has never
  /// picked a colour. The live accent is `Theme.of(context).colorScheme
  /// .primary`, driven by SettingsBloc — see main.dart.
  static const Color accent = Color(0xFFC8F000);

  // ── Text ──────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFCCCCCC);
  static const Color textMuted = Color(0xFF888888);

  // ── Semantic ──────────────────────────────────────────────
  /// Positive log entries (early / overtime)
  static const Color positive = Color(0xFFC8F000);

  /// Negative log entries (late) and destructive actions
  static const Color negative = Color(0xFFE06060);

  /// Default border colour
  static const Color border = Color(0xFF3A3A3A);

  /// Dashed / muted border colour
  static const Color borderDashed = Color(0xFF888888);

  // ── Calendar (redesign) ───────────────────────────────────
  /// Calendar screen background
  static const Color calendarBackground = Color(0xFF1C1C1D);

  /// Agenda section header strip
  static const Color agendaHeader = Color(0xFF1E1E1E);

  /// Agenda event / "No event" row
  static const Color agendaRow = Color(0xFF000000);

  /// Primary text on calendar rows
  static const Color calendarText = Color(0xFFEDEDED);

  /// Secondary text on calendar rows (clock in/out times)
  static const Color calendarTextSecondary = Color(0xFFBCBCBC);

  // ── Cat colours ───────────────────────────────────────────
  // The colour of each kind of day, as drawn in the cats (assets/cats) and used
  // wherever the app marks that kind of day.

  /// Bonus time: the bonus cat, the bonus amount in the agenda, the Night
  /// "Bonus earned" figure.
  static const Color bonusGreen = Color(0xFF2AB26E);

  /// Vacation: the vacation cat, the ring around a vacation paid from the time
  /// bank, the Night "Vacation days" figure.
  static const Color vacationPink = Color(0xFFB22A7C);

  /// Remote work: the remote cat, the Night "Remote" figure.
  static const Color remotePurple = Color(0xFF70017A);

  /// A normal shift: the worker cat.
  static const Color workerBlue = Color(0xFF00BCD1);

  /// Left early: the early-leave cat.
  static const Color lateRed = Color(0xFFFF0004);

  // ── Add log popup (redesign) ──────────────────────────────
  /// Input fields and the slider track
  static const Color popupField = Color(0xFF3B3B3B);

  /// "Cancel" button
  static const Color popupCancel = Color(0xFF2F2F31);

  // ── Toggle ────────────────────────────────────────────────
  static const Color toggleOff = Colors.transparent;
}
