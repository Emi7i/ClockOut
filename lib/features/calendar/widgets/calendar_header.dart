import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common_widgets/common_widgets.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';

class CalendarHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onBack;
  final VoidCallback? onTitleTap;
  final VoidCallback? onGoToToday;
  final VoidCallback? onDeleteLogs;

  const CalendarHeader({
    super.key,
    required this.month,
    required this.onBack,
    this.onTitleTap,
    this.onGoToToday,
    this.onDeleteLogs,
  });

  static const double height = 56;
  static const titleKey = ValueKey('calendar-title');
  static const moreKey = ValueKey('calendar-more');
  static const goToTodayKey = ValueKey('calendar-go-to-today');
  static const deleteLogsKey = ValueKey('calendar-delete-logs');

  PopupMenuItem<VoidCallback> _menuItem(
    BuildContext context,
    Key key,
    String label,
    VoidCallback action,
  ) =>
      PopupMenuItem(
        key: key,
        value: action,
        child: Text(
          label,
          style: AppTextStyles.popupButton
              .copyWith(color: AppPalette.of(context).text),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          Center(
            child: InkWell(
              key: titleKey,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              onTap: onTitleTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormatter.monthYear(month),
                      style:
                          AppTextStyles.calendarTitle.copyWith(color: accent),
                    ),
                    const SizedBox(width: 4),
                    SvgPicture.asset(
                      'assets/icons/collapse_month.svg',
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            child: BackChevron(onTap: onBack, fontSize: 28),
          ),
          Positioned(
            right: 3,
            child: PopupMenuButton<VoidCallback>(
              key: moreKey,
              enabled: onGoToToday != null || onDeleteLogs != null,
              color: AppPalette.of(context).card,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                if (onGoToToday != null)
                  _menuItem(context, goToTodayKey, 'Go to today', onGoToToday!),
                if (onDeleteLogs != null)
                  _menuItem(
                      context, deleteLogsKey, 'Delete logs…', onDeleteLogs!),
              ],
              icon: SvgPicture.asset(
                'assets/icons/more_options.svg',
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                  AppPalette.of(context).textSoft,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
