import 'dart:convert';

import 'package:essentiel/env.dart';
import 'package:essentiel/game/game.dart';
import 'package:essentiel/game/play_card.dart';
import 'package:essentiel/game/reading_view.dart';
import 'package:essentiel/resources/category.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final client = MockClient(
    (request) async => http.Response(
      jsonEncode(
        request.url.path == '/api/categories'
            ? {
                'categories': [
                  {'name': 'Vie', 'color': '#ff0000'},
                  {'name': 'Service', 'color': '#62D739'},
                ],
              }
            : {
                'questions': [
                  {'question': 'Vie un', 'category': 'Vie'},
                  {
                    'question': 'Vie parents',
                    'category': 'Vie',
                    'forParents': true,
                  },
                  {'question': 'Service un', 'category': 'Service'},
                ],
              },
      ),
      200,
    ),
  );

  void gameTest(
    String description,
    Size screen,
    Future<void> Function(WidgetTester) body,
  ) {
    testWidgets(description, (tester) async {
      for (final channel in ['method', 'accelerometer']) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel('dev.fluttercommunity.plus/sensors/$channel'),
          (call) async => null,
        );
      }
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Env(backendApiUrl: 'http://backend');
      SharedPreferences.setMockInitialValues({'isFirstLaunch': false});
      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: Game()));
        await tester.pumpAndSettle();
        await body(tester);
      }, () => client);
    });
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String open(WidgetTester tester) =>
      tester.widget<PlayCard>(find.byType(PlayCard)).card.question!;

  GameState state(WidgetTester tester) =>
      tester.state<GameState>(find.byType(Game));

  const phone = Size(390, 844);

  gameTest('cards are drawn once each, then shuffled again', phone, (
    tester,
  ) async {
    final seen = <String>{};
    await tap(tester, find.text('Tirer une carte'));
    seen.add(open(tester));
    for (var i = 0; i < 2; i++) {
      await tap(tester, find.text('Carte suivante'));
      seen.add(open(tester));
    }
    expect(seen, hasLength(3));

    await tap(tester, find.text('Carte suivante'));
    expect(find.text('Toutes les cartes ont été tirées'), findsOneWidget);
    await tap(tester, find.text('Mélanger à nouveau'));
    expect(find.text('3 cartes restantes'), findsOneWidget);
  });

  gameTest('a card can be swiped away, and back', phone, (tester) async {
    await tap(tester, find.text('Tirer une carte'));
    final first = open(tester);
    await tester.drag(find.byType(PlayCard), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(open(tester), isNot(first));

    await tester.drag(find.byType(PlayCard), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(open(tester), first);
  });

  gameTest('the start card can be swiped, and so can the space around', phone, (
    tester,
  ) async {
    await tester.drag(find.byType(CardPile), const Offset(-200, 0));
    await tester.pumpAndSettle();
    final first = open(tester);

    // From the edge of the screen, beside the card
    final card = tester.getCenter(find.byType(PlayCard));
    await tester.dragFrom(Offset(8, card.dy), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(open(tester), isNot(first));
  });

  gameTest('cards can be swiped while reading in large type', phone, (
    tester,
  ) async {
    await tap(tester, find.text('Tirer une carte'));
    final first = open(tester);
    await tap(tester, find.byTooltip('Lire en grand'));

    await tester.drag(find.byType(ReadingView), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.byType(ReadingView), findsOneWidget);
    expect(find.text(first), findsNothing);

    await tester.drag(find.byType(ReadingView), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(open(tester), first);
  });

  gameTest('a question can be read in large type', phone, (tester) async {
    await tap(tester, find.text('Tirer une carte'));
    await tap(tester, find.byTooltip('Lire en grand'));
    expect(find.byType(ReadingView), findsOneWidget);

    // The back button closes it, not the game
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReadingView), findsNothing);
    expect(find.byType(PlayCard), findsOneWidget);
  });

  Finder filter(String name) => find.widgetWithText(OutlinedButton, name);

  Future<void> press(
    WidgetTester tester,
    String name, {
    bool long = false,
  }) async {
    await tester.ensureVisible(filter(name));
    await tester.pumpAndSettle();
    long
        ? await tester.longPress(filter(name))
        : await tester.tap(filter(name));
    await tester.pumpAndSettle();
  }

  Set<String?> questions(WidgetTester tester) =>
      state(tester).pool.map((c) => c.question).toSet();

  const all = {'Vie un', 'Vie parents', 'Service un'};

  gameTest('one tap picks a single filter, and more can be added', phone, (
    tester,
  ) async {
    await press(tester, 'Service');
    expect(questions(tester), {'Service un'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(CATEGORY_FILTER_PREF_KEY), ['Service']);

    await press(tester, 'Parents');
    expect(questions(tester), {'Service un', 'Vie parents'});

    await press(tester, 'Tout');
    expect(questions(tester), all);
  });

  gameTest('removing the last filter brings everything back', phone, (
    tester,
  ) async {
    await press(tester, 'Service');
    await press(tester, 'Service');
    expect(questions(tester), all);
  });

  gameTest('a long press leaves a single category out', phone, (tester) async {
    await press(tester, 'Service', long: true);
    expect(questions(tester), {'Vie un', 'Vie parents'});
  });

  gameTest('tapping what is already selected keeps the cards drawn', phone, (
    tester,
  ) async {
    await tap(tester, find.text('Tirer une carte'));
    await press(tester, 'Tout');
    expect(find.byType(PlayCard), findsOneWidget);
  });

  // Overflows fail the test
  for (final screen in const [
    Size(320, 568),
    Size(390, 844),
    Size(844, 390),
    Size(667, 320),
    Size(1024, 768),
    Size(1920, 1080),
  ]) {
    gameTest('everything fits a $screen screen', screen, (tester) async {
      await tap(tester, find.text('Tirer une carte'));
      await tap(tester, find.byTooltip('Lire en grand'));
    });
  }
}
