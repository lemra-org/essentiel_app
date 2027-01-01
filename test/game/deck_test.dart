import 'dart:math';

import 'package:essentiel/game/deck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Deck<String> update(List<String> shown, List<String> fresh,
          {int? selected}) =>
      updateDeck<String>(shown, fresh,
          key: (card) => card, selected: selected, random: Random(1));

  test('cards keep their order, new ones are added, removed ones leave', () {
    final deck = update(['c', 'a', 'gone', 'b'], ['a', 'b', 'c', 'new']);
    expect(deck.cards.where((card) => card != 'new'), ['c', 'a', 'b']);
    expect(deck.cards, contains('new'));
    expect(deck.selected, isNull);
  });

  test('the selected card stays selected, and no other card moves', () {
    for (var seed = 0; seed < 50; seed++) {
      final deck = updateDeck<String>(
          ['gone', 'a', 'b', 'c'], ['a', 'b', 'c', 'd', 'e'],
          key: (card) => card, selected: 2, random: Random(seed));
      expect(deck.cards[deck.selected!], 'b');
      expect(deck.cards.where((card) => card != 'd' && card != 'e'),
          ['a', 'b', 'c']);
    }
  });

  test('a removed selected card is no longer selected', () {
    expect(update(['a', 'b'], ['a'], selected: 1).selected, isNull);
  });

  test('the selection follows its card', () {
    final deck = update(['a', 'b', 'c'], ['c'], selected: 2);
    expect(deck.cards, ['c']);
    expect(deck.selected, 0);
  });
}
