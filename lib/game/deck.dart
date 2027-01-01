import 'dart:math';

class Deck<T> {
  final List<T> cards;
  final int? selected;

  Deck(this.cards, this.selected);
}

/// Brings the deck on screen up to date without disturbing the players: cards
/// keep their order, new ones are slipped in at random, and the selected card
/// stays where it is (unless it was removed).
Deck<T> updateDeck<T>(List<T> shown, List<T> fresh,
    {required String Function(T) key, int? selected, Random? random}) {
  final added = <String, List<T>>{};
  for (final card in fresh) {
    added.putIfAbsent(key(card), () => []).add(card);
  }

  final cards = <T>[];
  int? newSelected;
  for (var i = 0; i < shown.length; i++) {
    final matches = added[key(shown[i])];
    if (matches == null || matches.isEmpty) continue; // removed
    if (i == selected) newSelected = cards.length;
    cards.add(matches.removeAt(0));
  }

  final randomizer = random ?? Random();
  for (final card in added.values.expand((cards) => cards)) {
    final position = randomizer.nextInt(cards.length + 1);
    if (newSelected != null && position <= newSelected) newSelected++;
    cards.insert(position, card);
  }

  if (newSelected != null && selected! < cards.length) {
    final card = cards[selected];
    cards[selected] = cards[newSelected];
    cards[newSelected] = card;
    newSelected = selected;
  }
  return Deck(cards, newSelected);
}
