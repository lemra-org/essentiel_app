import 'package:essentiel/game/card_text.dart';
import 'package:essentiel/game/cards.dart';
import 'package:essentiel/game/play_card.dart';
import 'package:essentiel/resources/palette.dart';
import 'package:material_ui/material_ui.dart';

/// The question alone, in large type, to pass the phone around
class ReadingView extends StatelessWidget {
  const ReadingView({super.key, required this.card, required this.onClose});

  final EssentielCardData card;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final color = card.category!.color!;
    final large = MediaQuery.of(context).size.shortestSide >= 600;
    return Material(
      color: Colors.white,
      // The colour band stays below the status bar, where it can be seen
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(height: 14, color: color),
            Expanded(
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: ScrollableCardText(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  card.category!.title!,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    color: muted,
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Text(
                                  card.question!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: questionSize(
                                      card.question!,
                                      sizes: large
                                          ? [64, 52, 44]
                                          : [40, 34, 28],
                                    ),
                                    height: 1.4,
                                    color: readableOnWhite(color),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: OutlinedButton(
                        onPressed: onClose,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(140, 52),
                          foregroundColor: ink,
                          side: const BorderSide(color: ink, width: 2),
                        ),
                        child: const Text(
                          'Fermer',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
