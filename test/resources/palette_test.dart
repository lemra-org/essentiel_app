import 'package:essentiel/resources/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Category colours come from the sheet: any of them must remain readable
  test('any category colour can be read', () {
    for (final color in [
      ...rainbow,
      Colors.white,
      Colors.black,
      Colors.yellow,
    ]) {
      // On a light card and on a dark one
      for (final card in [Colors.white, const Color(0xFF17151F)]) {
        expect(
          contrast(readableOn(color, card), card),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(contrast(textOn(color), color), greaterThanOrEqualTo(4));
    }
  });
}
