import 'dart:math' as math;

/// Captions curved above the dashed ring while a shift runs. Pure logic: the
/// caption for a moment is *calculated* from the persisted clock-in time, so it
/// is the same after a restart. The 10 captions are dealt in an order seeded by
/// the clock-in time, one per full hour: all show before any repeats (none
/// within an 8 h shift); later decks never start with the last caption.
abstract final class CaptionPool {
  /// Without their trailing dots: the dots are animated.
  static const List<String> captions = [
    'Feeding cats',
    'Planting trees',
    'Stealing socks',
    'Petting cows',
    'Stealing cows',
    'Working for Illuminati',
    'Spying on the government',
    'Building pigeons',
    'Sabotaging AGI',
    'Investigating AI',
  ];

  static const Duration holdFor = Duration(hours: 1);

  static String captionFor(DateTime clockedInAt, int hour) {
    final h = hour < 0 ? 0 : hour;
    return _deck(clockedInAt, h ~/ captions.length)[h % captions.length];
  }

  static String captionAt(DateTime clockedInAt, DateTime now) =>
      captionFor(clockedInAt, now.difference(clockedInAt).inHours);

  static List<String> _deck(DateTime clockedInAt, int cycle) {
    final random = math.Random(
      clockedInAt.millisecondsSinceEpoch ^ (cycle * 0x9E3779B1),
    );
    final deck = [...captions]..shuffle(random);
    if (cycle > 0 && deck.first == _deck(clockedInAt, cycle - 1).last) {
      final first = deck[0];
      deck[0] = deck[1];
      deck[1] = first;
    }
    return deck;
  }
}
