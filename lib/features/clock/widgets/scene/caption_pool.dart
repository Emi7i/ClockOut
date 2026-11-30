import 'dart:math' as math;

/// The little captions curved above the dashed ring while a shift runs
/// ("Feeding cats ...").
///
/// Pure logic, no widgets. Nothing is remembered in memory: the caption for a
/// moment of the shift is *calculated* from the persisted clock-in time, so it
/// is the same after an app restart and the orbit, timer and caption never
/// disagree.
///
/// A new caption starts every full hour of the shift. The 10 captions are
/// dealt in a shuffled order that is fixed by the clock-in time, so all of
/// them show before any repeats (a shift is 8 h, so within a shift none repeats
/// at all). Past hour 10 the deck is shuffled again, never starting with the
/// caption that ended the previous deck.
abstract final class CaptionPool {
  /// The captions, WITHOUT their trailing dots: the dots are animated.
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

  /// How long one caption stays up.
  static const Duration holdFor = Duration(hours: 1);

  /// The caption for the [hour]th full hour of a shift that started at
  /// [clockedInAt] (hour 0 is the first hour).
  static String captionFor(DateTime clockedInAt, int hour) {
    final h = hour < 0 ? 0 : hour;
    return _deck(clockedInAt, h ~/ captions.length)[h % captions.length];
  }

  /// The caption to show at [now]: [captionFor] with the hour counted from
  /// [clockedInAt].
  static String captionAt(DateTime clockedInAt, DateTime now) =>
      captionFor(clockedInAt, now.difference(clockedInAt).inHours);

  /// The shuffled order of one cycle of [captions.length] hours.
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
