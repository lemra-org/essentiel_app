import 'package:essentiel/main.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class Env {
  static Env? value;

  // Base URL of the backend API; empty means the same origin (web)
  final String backendApiUrl;

  Env({required this.backendApiUrl}) {
    value = this;
  }

  void init() async {
    debugPrint("******* Running with env: ${this.name} *******");

    WidgetsFlutterBinding.ensureInitialized();

    // The font is bundled, so that the app looks the same offline
    GoogleFonts.config.allowRuntimeFetching = false;
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(
          ['Chilanka'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    });

    //Force portrait-mode
    await SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
    runApp(MyApp(this));
  }

  String get name => runtimeType.toString();
}
