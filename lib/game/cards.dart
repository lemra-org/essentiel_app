import 'package:essentiel/resources/category.dart';

class EssentielCardData {
  final QuestionCategory? category;
  final String? question;
  final bool isForCouples;
  final bool isForParents;
  final bool isForParentChild;
  final bool isForInternalMood;

  const EssentielCardData({
    required this.category,
    required this.question,
    this.isForInternalMood = false,
    this.isForCouples = false,
    this.isForParents = false,
    this.isForParentChild = false,
  });

  factory EssentielCardData.fromGSheet(Map<String, dynamic> json) {
    final question = json['Question'];
    final categoryName = json['Catégorie'];
    return EssentielCardData(
      category: CategoryStore.findByName(categoryName),
      question: question,
      isForInternalMood:
          question != null &&
          question.toString().toLowerCase().contains("météo"),
      isForCouples:
          json["Pour Couples"]?.toString().toLowerCase() == "Oui".toLowerCase(),
      isForParents:
          (json["Pour Parents"]?.toString().toLowerCase() ==
              "Oui".toLowerCase()) ||
          (json["Pour Familles"]?.toString().toLowerCase() ==
              "Oui".toLowerCase()),
      isForParentChild: categoryName?.toString() == "Parent - Enfant",
    );
  }
}
