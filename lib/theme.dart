import 'package:essentiel/resources/palette.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themePreferenceKey = 'theme_mode';

/// The theme the player chose. By default, that of the device.
final themeMode = ValueNotifier(ThemeMode.system);

/// Never throws: the app must start even if the choice cannot be read
Future<void> loadThemeMode() async {
  String? saved;
  try {
    final prefs = await SharedPreferences.getInstance();
    saved = prefs.getString(_themePreferenceKey);
  } catch (e) {
    debugPrint('Could not read the chosen theme: $e');
  }
  themeMode.value = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
}

/// Applies [mode] at once. False if it could not be saved for the next start.
Future<bool> saveThemeMode(ThemeMode mode) async {
  themeMode.value = mode;
  try {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_themePreferenceKey, mode.name);
  } catch (e) {
    debugPrint('Could not save the chosen theme: $e');
    return false;
  }
}

/// The logo whose lettering shows on the current background
String logoAsset(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? 'assets/images/essentiel_logo_dark.png'
    : 'assets/images/essentiel_logo.svg.png';

/// In the colour scheme, `surface` is the background, `surfaceContainerLowest`
/// the cards, `onSurface` the ink and `outline` the edge of the cards
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? Colors.black : paper;
  final text = dark ? paper : ink;
  final theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: ink, brightness: brightness)
        .copyWith(
          primary: text,
          onPrimary: dark ? ink : paper,
          surface: background,
          onSurface: text,
          onSurfaceVariant: dark ? const Color(0xFFB6B1C2) : muted,
          surfaceContainerLowest: dark ? const Color(0xFF17151F) : Colors.white,
          outline: dark ? const Color(0xFF6B667A) : ink,
          outlineVariant: dark
              ? const Color(0xFF45414F)
              : const Color(0xFFB9B3C4),
        ),
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    filledButtonTheme: dark
        ? FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: inkOnBlack,
              foregroundColor: paper,
            ),
          )
        : null,
  );
  // Buttons and menus use the handwritten font too
  final font = GoogleFonts.chilanka().fontFamily;
  return theme.copyWith(
    textTheme: GoogleFonts.chilankaTextTheme(theme.textTheme)
        .apply(bodyColor: text, displayColor: text),
    primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: font),
  );
}
