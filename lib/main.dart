import 'package:essentiel/env.dart';
import 'package:essentiel/environments/dev.dart';
import 'package:essentiel/game/game.dart';
import 'package:essentiel/theme.dart';
import 'package:material_ui/material_ui.dart';

void main() => Dev().init();

class MyApp extends StatelessWidget {
  final Env env;

  MyApp(this.env);

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Essentiel',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: mode,
        home: const Game(),
      ),
    );
  }
}
