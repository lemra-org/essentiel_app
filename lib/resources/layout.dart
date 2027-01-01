import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Whether to use the oversized text and controls meant for big web screens.
///
/// Phone browsers must use the same sizes as the native app: the large ones push
/// controls off screen. Both sides are checked, so that a phone in landscape
/// still counts as a phone.
bool useLargeSizes(Size screen, {bool isWeb = kIsWeb}) =>
    isWeb && screen.shortestSide >= 600;

extension LargeSizes on BuildContext {
  bool get largeSizes => useLargeSizes(MediaQuery.of(this).size);
}
