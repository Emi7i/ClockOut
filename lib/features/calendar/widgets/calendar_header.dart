import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common_widgets/common_widgets.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';

class CalendarHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onBack;
  final VoidCallback? onTitleTap;
  final VoidCallback? onMoreTap;

  const CalendarHeader({
    super.key,
    required this.month,
    required this.onBack,
    this.onTitleTap,
    this.onMoreTap,
  });

  static const double height = 56;
  static const titleKey = ValueKey('calendar-title');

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
            child: IconButton(
              onPressed: onMoreTap,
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
