import 'dart:convert';
import 'dart:io';

import 'package:essentiel/env.dart';
import 'package:essentiel/game/game.dart';
import 'package:essentiel/services/card_cache.dart';
import 'package:essentiel/services/card_snapshot.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

CardSnapshot snapshot(List<String> questions) => CardSnapshot([
      {'name': 'Vie', 'color': '#ff0000'}
    ], [
      for (final q in questions) {'question': q, 'category': 'Vie'}
    ]);

/// A backend that can be unreachable, or slow
class FakeServer {
  bool online = false;
  Duration delay = Duration.zero;
  CardSnapshot cards = snapshot(['From server']);
  // When set, forced refreshes get these, after refreshDelay
  CardSnapshot? refreshed;
  Duration refreshDelay = Duration.zero;
  final requests = <Uri>[];

  late final client = MockClient((request) async {
    requests.add(request.url);
    final forced = request.url.queryParameters['refresh'] == 'true';
    final answer = forced ? refreshed ?? cards : cards;
    await Future.delayed(forced ? refreshDelay : delay);
    if (!online) throw const SocketException('offline');
    final data = json.decode(answer.encode()) as Map<String, dynamic>;
    final name = request.url.pathSegments.last;
    return http.Response(json.encode({name: data[name]}), 200);
  });
}

Future<void> wait(WidgetTester tester, Duration duration) async {
  // Background animations never settle: advance the clock by hand
  for (var t = Duration.zero;
      t < duration;
      t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Set<String?> shownQuestions(WidgetTester tester) => tester
    .widgetList<EssentielCardWidget>(find.byType(EssentielCardWidget))
    .map((card) => card.cardData!.question)
    .toSet();

void main() {
  setUp(() {
    Env(backendApiUrl: 'http://backend');
    SharedPreferences.setMockInitialValues({'isFirstLaunch': false});
  });

  void gameTest(String description,
      Future<void> Function(WidgetTester, FakeServer) body) {
    testWidgets(description, (tester) async {
      // Shake detection has no sensors to listen to here
      for (final channel in ['method', 'accelerometer']) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            MethodChannel('dev.fluttercommunity.plus/sensors/$channel'),
            (call) async => null);
      }
      final server = FakeServer();
      await http.runWithClient(() async {
        await body(tester, server);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 40));
      }, () => server.client);
    });
  }

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Game()));
    await wait(tester, const Duration(seconds: 5));
  }

  test('the app ships with cards that can all be shown', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final bundled = await CardCache.load();
    bundled.registerCategories();
    expect(bundled.questions.length, greaterThan(100));
    expect(bundled.buildCards().length, bundled.questions.length);
  });

  gameTest('offline, the saved cards are shown', (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    await start(tester);
    expect(shownQuestions(tester), {'Saved'});
  });

  gameTest('offline on first launch, the bundled cards are shown',
      (tester, server) async {
    await start(tester);
    expect(shownQuestions(tester).length, greaterThan(1));
  });

  final banner = find.textContaining('Hors ligne');

  gameTest('a banner shows while offline, and leaves once back online',
      (tester, server) async {
    // Same cards on both sides: the banner must go even if nothing changes
    await CardCache.save(server.cards);
    await start(tester);
    expect(banner, findsOneWidget);

    server.online = true;
    await wait(tester, const Duration(seconds: 31));
    expect(banner, findsNothing);
  });

  gameTest('no banner when the server answers', (tester, server) async {
    server.online = true;
    await start(tester);
    expect(banner, findsNothing);
  });

  gameTest('the cards are updated once back online', (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    await start(tester);

    server.online = true;
    await wait(tester, const Duration(seconds: 31));

    expect(shownQuestions(tester), {'From server'});
    expect((await CardCache.load()).encode(), server.cards.encode());
  });

  gameTest('the cards are updated when the app is resumed',
      (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    await start(tester);

    server.online = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await wait(tester, const Duration(seconds: 1));

    expect(shownQuestions(tester), {'From server'});
  });

  gameTest('a slow server does not delay the game', (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    server.online = true;
    server.delay = const Duration(seconds: 4); // 8 for both requests

    await start(tester);
    expect(shownQuestions(tester), {'Saved'});

    await wait(tester, const Duration(seconds: 5));
    expect(shownQuestions(tester), {'From server'});
  });

  gameTest('cards that cannot be shown do not replace the saved ones',
      (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    server.online = true;
    server.cards = CardSnapshot([
      {'name': 'Vie', 'color': '#ff0000'}
    ], [
      {'question': 'Orphan', 'category': 'Unknown'}
    ]);

    await start(tester);

    expect(shownQuestions(tester), {'Saved'});
    expect((await CardCache.load()).encode(), snapshot(['Saved']).encode());
  });

  gameTest('saved cards that cannot be shown give way to the bundled ones',
      (tester, server) async {
    await CardCache.save(CardSnapshot([], []));
    await start(tester);
    expect(shownQuestions(tester).length, greaterThan(1));
  });

  gameTest('the banner shows as soon as saved cards stand in for a slow server',
      (tester, server) async {
    server.online = true;
    server.delay = const Duration(seconds: 10);

    await start(tester);
    expect(banner, findsOneWidget);

    await wait(tester, const Duration(seconds: 20));
    expect(banner, findsNothing);
  });

  gameTest('retries skip the browser cache', (tester, server) async {
    await start(tester);
    server.requests.clear();
    server.online = true;
    await wait(tester, const Duration(seconds: 31));
    expect(server.requests, isNotEmpty);
    expect(server.requests.every((uri) => uri.query.isNotEmpty), isTrue);
  });

  gameTest('a retry does not override a reload asked by the player',
      (tester, server) async {
    await CardCache.save(snapshot(['Saved']));
    await start(tester);
    server.online = true;
    server.refreshed = snapshot(['Reloaded']);
    // Long enough for the retry timer to fire in the meantime
    server.refreshDelay = const Duration(seconds: 14);

    await tester.tap(find.byTooltip('Menu'));
    await wait(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Recharger les cartes'));
    await wait(tester, const Duration(seconds: 35));

    expect(shownQuestions(tester), {'Reloaded'});
  });

  gameTest('a card picked as an update arrives is the one that opens',
      (tester, server) async {
    await CardCache.save(snapshot(['One', 'Two', 'Three']));
    await start(tester);
    final cards = find.byType(EssentielCardWidget);
    final picked = tester.widgetList<EssentielCardWidget>(cards).last;
    final question = picked.cardData!.question!;

    // The others are removed while the list is still scrolling to the card
    server.online = true;
    server.cards = snapshot([question]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.tap(cards.last);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await wait(tester, const Duration(seconds: 2));

    expect(find.text(question), findsOneWidget);
  });

  gameTest('an update leaves the open card open', (tester, server) async {
    await CardCache.save(snapshot(['One', 'Two']));
    await start(tester);
    await tester.tap(find.byType(EssentielCardWidget).first);
    await wait(tester, const Duration(seconds: 2));
    final open = tester
        .widgetList<EssentielCardWidget>(find.byType(EssentielCardWidget))
        .firstWhere((card) => card.selected!)
        .cardData!
        .question!;

    server.online = true;
    server.cards = snapshot(['One', 'Two', 'Three']);
    await wait(tester, const Duration(seconds: 31));

    expect(shownQuestions(tester), {'One', 'Two', 'Three'});
    expect(find.text(open), findsOneWidget);
  });
}
