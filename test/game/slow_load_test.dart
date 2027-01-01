import 'dart:convert';

import 'package:essentiel/env.dart';
import 'package:essentiel/game/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('cards that are slow to load are still shuffled', (tester) async {
    // Shake detection has no sensors to listen to here
    for (final channel in ['method', 'accelerometer']) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel('dev.fluttercommunity.plus/sensors/$channel'),
          (call) async => null);
    }
    Env(backendApiUrl: 'http://backend');
    SharedPreferences.setMockInitialValues({'isFirstLaunch': false});
    final questions = List.generate(30, (i) => 'Question $i');
    final client = MockClient((request) async {
      await Future.delayed(const Duration(seconds: 1));
      return http.Response(
          jsonEncode(request.url.path == '/api/categories'
              ? {
                  'categories': [
                    {'name': 'Vie', 'color': '#ff0000'}
                  ]
                }
              : {
                  'questions': [
                    for (final q in questions)
                      {'question': q, 'category': 'Vie'}
                  ]
                }),
          200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: Game()));
      // Background animations never settle: advance the clock by hand
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }, () => client);

    expect(tester.takeException(), isNull);
    final shown = tester
        .widgetList<EssentielCardWidget>(find.byType(EssentielCardWidget))
        .map((card) => card.cardData!.question)
        .toList();
    expect(shown, isNotEmpty);
    expect(shown, isNot(questions.take(shown.length).toList()));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
