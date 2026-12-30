import 'package:essentiel/env.dart';

void main() {
  WebDev().init();
}

class WebDev extends Env {
  // Relative URL (same origin): nginx proxies /api/* to the backend service
  WebDev() : super(backendApiUrl: '');
}
