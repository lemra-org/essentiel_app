import 'package:essentiel/game/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpCard(WidgetTester tester,
      {required bool selected, required bool noCardSelected}) {
    return tester.pumpWidget(MaterialApp(
      home: Center(
        child: EssentielCardWidget(
          index: 0,
          cardData: null,
          selected: selected,
          noCardSelected: noCardSelected,
        ),
      ),
    ));
  }

  // Mobile browsers use Flutter's HTML renderer, which throws on unsupported
  // blend modes (dstOver among them) and freezes the whole game.
  testWidgets('a card that is not dimmed has no color filter', (tester) async {
    await pumpCard(tester, selected: false, noCardSelected: true);
    expect(find.byType(ColorFiltered), findsNothing);

    await pumpCard(tester, selected: true, noCardSelected: false);
    expect(find.byType(ColorFiltered), findsNothing);
  });

  testWidgets('a card is dimmed when another one is selected', (tester) async {
    await pumpCard(tester, selected: false, noCardSelected: false);
    expect(
      tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
      const ColorFilter.mode(Colors.grey, BlendMode.darken),
    );
  });
}
