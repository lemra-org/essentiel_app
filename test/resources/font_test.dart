import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  testWidgets('the app font ships with the app', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // A font that is not in the assets fails while loading
    await tester.runAsync(() async {
      GoogleFonts.chilanka();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    expect(tester.takeException(), isNull);
  });
}
