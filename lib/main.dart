import 'package:essentiel/env.dart';
import 'package:essentiel/environments/dev.dart';
import 'package:essentiel/game/game.dart';
import 'package:essentiel/resources/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

void main() => Dev().init();

class MyApp extends StatelessWidget {
  final Env env;

  MyApp(this.env);

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Essentiel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: ink).copyWith(
          primary: ink,
          onPrimary: paper,
          surface: paper,
          onSurface: ink,
        ),
        scaffoldBackgroundColor: paper,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        textTheme: GoogleFonts.chilankaTextTheme().apply(
          bodyColor: ink,
          displayColor: ink,
        ),
        // Buttons and menus use the handwritten font too
        fontFamily: GoogleFonts.chilanka().fontFamily,
      ),
      home: const Game(),
    );
  }
}
