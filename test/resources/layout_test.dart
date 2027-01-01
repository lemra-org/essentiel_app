import 'dart:ui';

import 'package:essentiel/resources/layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('large sizes are for big web screens only', () {
    expect(useLargeSizes(const Size(1920, 950), isWeb: true), isTrue);
    expect(useLargeSizes(const Size(768, 1024), isWeb: true), isTrue);
    // Phones, in both orientations
    expect(useLargeSizes(const Size(390, 844), isWeb: true), isFalse);
    expect(useLargeSizes(const Size(844, 390), isWeb: true), isFalse);
    // Native apps never use them, whatever the screen
    expect(useLargeSizes(const Size(1200, 1920), isWeb: false), isFalse);
  });
}
