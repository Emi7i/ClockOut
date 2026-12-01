import 'package:material_ui/material_ui.dart';
import 'add_log_button.dart';
import '../../../domain/entities/log_entry.dart';
import 'log_editor_popup.dart';

/// The floating add button plus its popup, driven by ONE controller so they
/// stay in sync. Layers, bottom to top: scrim (tap to close), popup, button
/// (undimmed, so it doubles as the close control). Must be a direct child of a
/// [Stack] that fills the screen.
class AddLogLauncher extends StatefulWidget {
  const AddLogLauncher({super.key});

  /// How far the button reaches up from the bottom of the screen; content
  /// that scrolls beneath it needs this much room at its end.
  static const double clearance = AddLogButton.size + AddLogLauncherState._bottom;

  /// How far the button reaches in from the right edge of the screen.
  static const double sideClearance = AddLogButton.size + AddLogLauncherState._edge;

  @override
  State<AddLogLauncher> createState() => AddLogLauncherState();
}

class AddLogLauncherState extends State<AddLogLauncher>
    with SingleTickerProviderStateMixin {
  static const double _edge = 18;
  static const double _bottom = 24;

  static const double _popupMargin = 16;
  static const double _popupMaxWidth = 420;

  static const Color _scrimColor = Color(0x99000000);

  static const double _openTurns = 0.625;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late final Animation<double> _eased = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  late final Animation<double> _turns =
      Tween<double>(begin: 0, end: _openTurns).animate(_eased);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LogEntry? _editing;

  bool get _isOpen =>
      _controller.status == AnimationStatus.forward ||
      _controller.status == AnimationStatus.completed;

  void open({LogEntry? editing}) {
    setState(() => _editing = editing);
    _controller.forward();
  }

  void _toggle() => _isOpen ? _controller.reverse() : open();

  void _close() => _controller.reverse();

  Widget _centeredPopup() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 2 * _popupMargin)
            .clamp(LogEditorPopup.width, _popupMaxWidth);
        return SizedBox(
          width: width,
          height: width * LogEditorPopup.height / LogEditorPopup.width,
          child: FittedBox(
            child: LogEditorPopup(
              // A new state per log, so fields never carry over between logs.
              key: ValueKey(_editing?.id),
              editing: _editing,
              onClose: _close,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final isOpen = !_controller.isDismissed;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: FadeTransition(
                    opacity: _eased,
                    child: const ColoredBox(color: _scrimColor),
                  ),
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: FadeTransition(
                    opacity: _eased,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.6, end: 1).animate(_eased),
                      child: _centeredPopup(),
                    ),
                  ),
                ),
              ),
            ],
            Positioned(
              right: _edge,
              bottom: _bottom,
              child: AddLogButton(turns: _turns, onTap: _toggle),
            ),
          ],
        );
      },
    );
  }
}
