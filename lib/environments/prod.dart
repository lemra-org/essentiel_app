import 'package:essentiel/env.dart';

void main() => Prod().init();

class Prod extends Env {
  // No credentials here: the backend API holds them
  Prod() : super(backendApiUrl: 'https://jeu.essentiel-app.com');
}
