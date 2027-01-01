import 'dart:math';

/// The cards drawn so far, and which one is on the table. Cards are known by
/// key, so that the deck survives updates of the card list.
class PlayDeck {
  PlayDeck({Random? random}) : _random = random ?? Random();

  final Random _random;
  final _drawn = <String>[];
  // -1: nothing drawn yet. _drawn.length: every card has been drawn
  int _position = -1;

  String? get current =>
      _position >= 0 && _position < _drawn.length ? _drawn[_position] : null;
  bool get isStart => _position < 0;
  bool get isExhausted => _position >= 0 && _position >= _drawn.length;
  bool get canGoBack => _position > 0;

  /// The cards of [pool] still to be drawn
  Set<String> remaining(Iterable<String> pool) =>
      pool.toSet()..removeAll(_drawn);

  /// Goes forward: back through the cards returned from, then to a new card of
  /// [pool], never drawn before
  void next(Iterable<String> pool) {
    if (_position < _drawn.length - 1) {
      _position++;
      return;
    }
    final left = remaining(pool).toList();
    if (left.isNotEmpty) _drawn.add(left[_random.nextInt(left.length)]);
    // One past the end when there was nothing left to add
    _position = left.isEmpty ? _drawn.length : _drawn.length - 1;
  }

  void previous() {
    if (canGoBack) _position--;
  }

  void reset() {
    _drawn.clear();
    _position = -1;
  }

  /// Forgets the cards that no longer exist. The one on the table stays there,
  /// unless it is one of them.
  void retain(Set<String> existing) {
    final card = current;
    final exhausted = isExhausted;
    _drawn.retainWhere(existing.contains);
    if (exhausted) {
      _position = _drawn.isEmpty ? -1 : _drawn.length;
    } else {
      _position = card == null ? -1 : _drawn.indexOf(card);
    }
  }
}
