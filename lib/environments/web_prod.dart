import 'package:essentiel/env.dart';

void main() {
  WebProd().init();
}

class WebProd extends Env {
  // Relative URL (same origin): nginx proxies /api/* to the backend service
  WebProd() : super(backendApiUrl: '');
}
