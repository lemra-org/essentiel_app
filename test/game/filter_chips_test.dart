import 'package:essentiel/game/filter_chips.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the five essentials come first, each group in alphabetical order', () {
    // In the order of the sheet
    final (essentials, others) = groupFilters([
      for (final name in [
        'Vie fraternelle',
        'Prière',
        'Formation chrétienne',
        'Service',
        'Évangélisation',
        'Essentielles+',
        'Choisis la vie',
        'Parent - Enfant',
        'Parents',
        'Couples',
      ])
        CardFilter(name, Colors.red, selected: true),
    ]);

    expect(essentials.map((f) => f.name), [
      'Évangélisation',
      'Formation chrétienne',
      'Prière',
      'Service',
      'Vie fraternelle',
    ]);
    expect(others.map((f) => f.name), [
      'Choisis la vie',
      'Couples',
      'Essentielles+',
      'Parent - Enfant',
      'Parents',
    ]);
  });
}
