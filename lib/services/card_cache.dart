import 'dart:convert';

import 'package:essentiel/services/card_snapshot.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

/// The cards to show when the server cannot be reached
class CardCache {
  static const preferencesKey = 'cards_snapshot';

  /// Updated with tool/update_bundled_cards.sh
  static const bundledAsset = 'assets/data/cards.json';

  static Future<void> save(CardSnapshot snapshot) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(preferencesKey, snapshot.encode());
  }

  /// The last cards received from the server, or else those shipped with the app
  static Future<CardSnapshot> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(preferencesKey);
    if (saved != null) {
      try {
        final snapshot = CardSnapshot.decode(saved);
        if (snapshot.isPlayable) return snapshot;
        debugPrint('Ignoring saved cards, as none can be shown');
      } catch (e) {
        debugPrint('Ignoring unreadable saved cards: $e');
      }
    }
    // Not loadString: it decodes large files on another isolate, which never
    // answers in widget tests
    final bytes = await rootBundle.load(bundledAsset);
    return CardSnapshot.decode(utf8.decode(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes)));
  }
}
