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
      expect(
        contrast(readableOnWhite(color), Colors.white),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrast(textOn(color), color), greaterThanOrEqualTo(4));
    }
  });
}
