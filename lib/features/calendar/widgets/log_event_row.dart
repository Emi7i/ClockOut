import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/log_entry.dart';
import '../cat_assets.dart';
import 'bank_ring.dart';

/// A single log in the agenda: cat avatar, bonus/late summary, clock times.
class LogEventRow extends StatelessWidget {
  final LogEntry log;
  final VoidCallback? onEdit;

  const LogEventRow({super.key, required this.log, this.onEdit});

  static const double _avatarSize = 57;

  @override
  Widget build(BuildContext context) {
    final clockedIn = log.clockedInTime;
    final clockedOut = log.clockedOutTime;
    final palette = AppPalette.of(context);
    final detail =
        AppTextStyles.agendaEventDetail.copyWith(color: palette.detail);

    return Container(
      height: 94,
      color: palette.row,
      padding: const EdgeInsets.only(left: 15, right: 6),
      child: Row(
        children: [
          BankRing(
            active: log.usedBank,
            child: SvgPicture.asset(
              CatAssets.themed(CatAssets.forLog(log), light: palette.isLight),
              width: _avatarSize,
              height: _avatarSize,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Title(log: log),
                const SizedBox(height: 6),
                if (log.usedBank) Text('Used time from bank', style: detail),
                if (clockedIn != null)
                  Text(
                    'Clocked in at ${DateFormatter.compactTime(clockedIn)}',
                    style: detail,
                  ),
                if (clockedOut != null)
                  Text(
                    'Clocked out at ${DateFormatter.compactTime(clockedOut)}',
                    style: detail,
                  ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: SvgPicture.asset(
                'assets/icons/edit.svg',
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                  palette.text,
                  BlendMode.srcIn,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final LogEntry log;
  const _Title({required this.log});

  @override
  Widget build(BuildContext context) {
    final amount = DateFormatter.bonusDuration(log.bonusTime);
    final title = AppTextStyles.agendaEventTitle
        .copyWith(color: AppPalette.of(context).text);

    switch (log.type) {
      case LogType.vacation:
        return Text('Vacation', style: title);
      case LogType.remote:
        return Text('Remote work', style: title);
      case LogType.normal:
        break;
    }

    return switch (log.status) {
      LogStatus.onTime => Text('Just in time', style: title),
      LogStatus.early => Text.rich(TextSpan(
          style: title,
          children: [
            const TextSpan(text: 'Bonus '),
            TextSpan(
              text: amount,
              style: const TextStyle(color: AppColors.bonusGreen),
            ),
          ],
        )),
      LogStatus.late => Text.rich(TextSpan(
          style: title,
          children: [
            const TextSpan(text: 'Left early '),
            TextSpan(
              text: amount,
              style: const TextStyle(color: AppColors.negative),
            ),
          ],
        )),
    };
  }
}
