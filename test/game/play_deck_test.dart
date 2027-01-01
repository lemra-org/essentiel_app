import 'dart:math';

import 'package:essentiel/game/play_deck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pool = ['a', 'b', 'c'];

  PlayDeck drawn(int times) {
    final deck = PlayDeck(random: Random(1));
    for (var i = 0; i < times; i++) {
      deck.next(pool);
    }
    return deck;
  }

  test('no card comes back until the deck is shuffled', () {
    final deck = PlayDeck(random: Random(1));
    final seen = <String>[];
    for (var i = 0; i < 3; i++) {
      deck.next(pool);
      seen.add(deck.current!);
    }
    expect(seen.toSet(), pool.toSet());

    deck.next(pool);
    expect(deck.isExhausted, isTrue);
    expect(deck.current, isNull);

    deck.reset();
    expect(deck.isStart, isTrue);
    expect(deck.remaining(pool), pool.toSet());
  });

  test('going back and forth shows the same cards', () {
    final deck = drawn(1);
    final first = deck.current;
    expect(deck.canGoBack, isFalse);
    deck.next(pool);
    final second = deck.current;

    deck.previous();
    expect(deck.current, first);
    deck.next(pool);
    expect(deck.current, second);
    expect(deck.remaining(pool), hasLength(1));
  });

  test('the card on the table stays when others are removed', () {
    final deck = drawn(1);
    final first = deck.current!;
    deck.next(pool);
    final second = deck.current!;

    deck.retain(pool.toSet()..remove(first));
    expect(deck.current, second);
    expect(deck.canGoBack, isFalse);
  });

  test('a removed card leaves the table', () {
    final deck = drawn(2);
    deck.retain(pool.toSet()..remove(deck.current));
    expect(deck.current, isNull);
    expect(deck.isStart, isTrue);
  });

  test('cards added once all were drawn can be drawn', () {
    final deck = drawn(4);
    deck.retain({...pool, 'd'});
    expect(deck.isExhausted, isTrue);
    deck.next([...pool, 'd']);
    expect(deck.current, 'd');
  });
}
