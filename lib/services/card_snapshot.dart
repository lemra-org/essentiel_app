import 'dart:convert';

import 'package:essentiel/game/cards.dart';
import 'package:essentiel/resources/category.dart';

/// The categories and questions of one version of the sheet, as sent by the
/// backend. It is what gets bundled with the app and saved on the device.
class CardSnapshot {
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> questions;

  CardSnapshot(this.categories, this.questions);

  /// Reads `{"categories": [...], "questions": [...]}`
  factory CardSnapshot.decode(String source) {
    final data = json.decode(source) as Map<String, dynamic>;
    return CardSnapshot(
        List<Map<String, dynamic>>.from(data['categories'] as List),
        List<Map<String, dynamic>>.from(data['questions'] as List));
  }

  String encode() =>
      json.encode({'categories': categories, 'questions': questions});

  bool get isEmpty => categories.isEmpty || questions.isEmpty;

  /// Makes these the known categories, and returns them. Call it before
  /// [buildCards], as cards are matched to categories by name.
  List<QuestionCategory> registerCategories() {
    CategoryStore.clear();
    return categories.map((category) {
      final name = category['name'] as String;
      return CategoryStore.put(
          name, QuestionCategory(name, category['color'] as String?));
    }).toList(growable: false);
  }

  List<EssentielCardData> buildCards() => questions
      .map((question) => EssentielCardData.fromGSheet({
            'Question': question['question'] as String? ?? '',
            'Catégorie': question['category'] as String? ?? '',
            'Pour Couples': question['forCouples'] == true ? 'Oui' : 'Non',
            'Pour Parents': question['forParents'] == true ? 'Oui' : 'Non',
          }))
      // The two lists can reflect different versions of the sheet: skip cards
      // whose category is unknown, as they cannot be displayed
      .where((card) =>
          card.category != null &&
          card.question != null &&
          card.question!.trim().isNotEmpty)
      .toList(growable: false);
}
