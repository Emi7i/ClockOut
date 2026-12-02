import '../../core/constants/app_constants.dart';

class BonusStatus {
  final Duration balance;

  final int daysReady;

  final Duration remainder;

  final double progress;

  const BonusStatus({
    required this.balance,
    required this.daysReady,
    required this.remainder,
    required this.progress,
  });
}

/// An exact multiple of a day stays at the END of the track; it only wraps once
/// past it.
BonusStatus bonusStatus(
  Duration balance, {
  Duration perDay = AppConstants.bonusPerVacationDay,
}) {
  if (balance <= Duration.zero) {
    return BonusStatus(
      balance: balance,
      daysReady: 0,
      remainder: balance,
      progress: 0,
    );
  }
  final days = balance.inMicroseconds ~/ perDay.inMicroseconds;
  final remainder = balance - perDay * days;
  final progress = remainder == Duration.zero
      ? 1.0
      : remainder.inMicroseconds / perDay.inMicroseconds;
  return BonusStatus(
    balance: balance,
    daysReady: days,
    remainder: remainder,
    progress: progress,
  );
}
