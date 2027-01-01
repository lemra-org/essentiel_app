import 'dart:convert';

import 'package:essentiel/env.dart';
import 'package:essentiel/game/game.dart';
import 'package:essentiel/game/play_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('a long question can be scrolled, and shows that it can', (
    tester,
  ) async {
    for (final channel in ['method', 'accelerometer']) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('dev.fluttercommunity.plus/sensors/$channel'),
        (call) async => null,
      );
    }
    // A phone tall enough for the game, with a question that cannot fit
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Env(backendApiUrl: 'http://backend');
    SharedPreferences.setMockInitialValues({'isFirstLaunch': false});
    final question = List.filled(60, 'Une longue question.').join(' ');
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      return http.Response(
        jsonEncode(
          request.url.path == '/api/categories'
              ? {
                  'categories': [
                    {'name': 'Vie', 'color': '#ff0000'},
                  ],
                }
              : {
                  'questions': [
                    {'question': question, 'category': 'Vie'},
                  ],
                },
        ),
        200,
      );
    });
    Future<void> settle() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: Game()));
      await settle();
      await tester.tap(find.text('Tirer une carte'));
      await settle();

      expect(
        tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
        true,
      );
      final position = tester
          // The closest one: the whole table scrolls too, to pull to refresh
          .state<ScrollableState>(
            find
                .ancestor(
                  of: find.text(question),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(position.maxScrollExtent, greaterThan(0));

      // Drag from the visible part: the middle of the text is off the card
      final card = tester.getCenter(
        find.descendant(
          of: find.byType(PlayCard),
          matching: find.byType(SingleChildScrollView),
        ),
      );
      await tester.dragFrom(card, const Offset(0, -200));
      await settle();
      expect(position.pixels, greaterThan(0));

      // Pulling down past the top must not reload the cards, closing this one
      final before = requests;
      await tester.dragFrom(card, const Offset(0, 600));
      await settle();
      // Again, now that the text is at the top
      await tester.dragFrom(card, const Offset(0, 300));
      await settle();
      expect(requests, before);
      expect(find.text(question), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, () => client);
  });
}
