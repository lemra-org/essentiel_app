import 'package:essentiel/preferences.dart';
import 'package:essentiel/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    themeMode.value = ThemeMode.system;
  });

  testWidgets('the chosen theme is kept', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPreferencesDialog(context),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();
    expect(themeMode.value, ThemeMode.dark);

    // As on the next start
    themeMode.value = ThemeMode.system;
    await loadThemeMode();
    expect(themeMode.value, ThemeMode.dark);
  });

  test('the theme of the device is followed until one is chosen', () async {
    await loadThemeMode();
    expect(themeMode.value, ThemeMode.system);
  });
}
