import 'package:essentiel/env.dart';

void main() {
  Dev().init();
}

class Dev extends Env {
  // Override to use a local backend, e.g. from an Android emulator:
  // flutter run --dart-define BACKEND_API_URL=http://10.0.2.2:8080
  Dev()
      : super(
            backendApiUrl: const String.fromEnvironment('BACKEND_API_URL',
                defaultValue: 'https://jeu.essentiel-app.com'));
}
