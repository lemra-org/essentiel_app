import 'package:essentiel/preferences.dart';
import 'package:essentiel/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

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
    themeMode.value = ThemeMode.dark;
    await loadThemeMode();
    expect(themeMode.value, ThemeMode.system);
  });

  test('storage that fails does not stop the app', () async {
    // Forgets the instance of the other tests, which would not be read again
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = _BrokenStore();

    themeMode.value = ThemeMode.dark;
    await loadThemeMode();
    expect(themeMode.value, ThemeMode.system);

    expect(await saveThemeMode(ThemeMode.light), isFalse);
    expect(themeMode.value, ThemeMode.light);
  });
}

class _BrokenStore extends InMemorySharedPreferencesStore {
  _BrokenStore() : super.empty();

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) => throw Exception('no storage');
}
