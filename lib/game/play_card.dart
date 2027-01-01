import 'dart:math';

import 'package:essentiel/game/card_text.dart';
import 'package:essentiel/game/cards.dart';
import 'package:essentiel/resources/palette.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// The width the card text sizes are designed for
const _designWidth = 292.0;
const _radius = 22.0;

BoxDecoration _cardDecoration(Color color, {double elevation = 1}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(_radius),
      border: Border.all(color: ink, width: 2),
      boxShadow: [
        BoxShadow(
          color: ink.withValues(alpha: 0.16),
          blurRadius: 30 * elevation,
          offset: Offset(0, 16 * elevation),
        ),
      ],
    );

/// [face] on top of the fanned pile, as large as the space allows
class CardPile extends StatelessWidget {
  const CardPile({super.key, required this.face, required this.maxWidth});

  final Widget face;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The margins leave room for the corners of the fanned cards
        final height = max(0.0, constraints.maxHeight - 48);
        final width = min(maxWidth, max(0.0, constraints.maxWidth - 48));
        // Too little height for an upright card: a wide one leaves room to read
        final short = height < 260;
        final upright = min(width, height / 1.4);
        return Center(
          child: SizedBox(
            width: short ? width : upright,
            height: short ? height : min(height, upright * 1.5),
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final (angle, color) in const [
                  (-0.12, Color(0xFFF4E9D8)),
                  (0.09, Color(0xFFFBF2E3)),
                ])
                  Transform.rotate(
                    angle: angle,
                    child: DecoratedBox(
                      decoration: _cardDecoration(color, elevation: 0.5),
                    ),
                  ),
                face,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A plain face of the pile: before the first draw, and after the last
class BlankFace extends StatelessWidget {
  const BlankFace({super.key, required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _cardDecoration(Colors.white),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(_radius),
          onTap: onTap,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: children),
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon telling who a card is for, or that it asks about one's mood
Widget? cardBadge(EssentielCardData card, double scale) {
  if (card.isForParentChild) {
    return FaIcon(
      FontAwesomeIcons.childReaching,
      color: const Color(0xFFF06292),
      size: 44 * scale,
    );
  }
  if (card.isForParents || card.isForCouples) {
    return Image.asset(
      card.isForParents
          ? 'assets/images/family.png'
          : 'assets/images/couple.png',
      height: 52 * scale,
      width: 52 * scale,
    );
  }
  if (card.isForInternalMood) {
    return Wrap(
      spacing: 14 * scale,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.wb_sunny, color: const Color(0xFFF7B900), size: 36 * scale),
        for (final (icon, color) in [
          (FontAwesomeIcons.cloudSun, const Color(0xFFB5A347)),
          (FontAwesomeIcons.cloudSunRain, Colors.blueGrey),
          (FontAwesomeIcons.cloudRain, Colors.blue),
        ])
          FaIcon(icon, color: color, size: 30 * scale),
      ],
    );
  }
  return null;
}

/// The size of a question, smaller the longer it is
double questionSize(String question, {required List<double> sizes}) =>
    question.length < 60
    ? sizes[0]
    : (question.length < 110 ? sizes[1] : sizes[2]);

/// The drawn card. Tap for the next one, swipe left or right to move through
/// the deck.
class PlayCard extends StatefulWidget {
  const PlayCard({
    super.key,
    required this.card,
    required this.onNext,
    required this.onPrevious,
  });

  final EssentielCardData card;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  State<PlayCard> createState() => _PlayCardState();
}

class _PlayCardState extends State<PlayCard> {
  double _dragged = 0;

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final color = card.category!.color!;

    return GestureDetector(
      onTap: widget.onNext,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (details) => _dragged += details.delta.dx,
      onHorizontalDragEnd: (_) {
        if (_dragged.abs() < 45) return;
        _dragged < 0 ? widget.onNext() : widget.onPrevious();
      },
      child: DecoratedBox(
        decoration: _cardDecoration(Colors.white),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius - 2),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Follows the width, but not further than the height allows
                final scale = min(
                  constraints.maxWidth / _designWidth,
                  max(0.7, constraints.maxHeight / 420),
                );
                final badge = cardBadge(card, scale);
                // A phone in landscape: the icon scrolls along with the text
                final short = constraints.maxHeight < 300;
                final question = Text(
                  card.question!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: max(
                      16.0,
                      scale * questionSize(card.question!, sizes: [30, 25, 21]),
                    ),
                    height: 1.45,
                    color: readableOnWhite(color),
                  ),
                );
                return Column(
                  children: [
                    if (badge != null && !short)
                      Padding(
                        padding: EdgeInsets.only(top: 20 * scale),
                        child: badge,
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 12,
                        ),
                        child: Center(
                          child: ScrollableCardText(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (badge != null && short) badge,
                                question,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: short ? 6 : 14,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        border: const Border(
                          top: BorderSide(color: ink, width: 2),
                        ),
                      ),
                      child: Text(
                        card.category!.title!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: max(15.0, 20 * scale),
                          color: textOn(color),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Flips a newly drawn card onto the pile. Give it a new key for each draw.
class DealIn extends StatelessWidget {
  const DealIn({super.key, required this.fromLeft, required this.child});

  final bool fromLeft;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = fromLeft ? -1.0 : 1.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        final left = 1 - value;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..translateByDouble(0, 46 * left, 0, 1)
            ..rotateZ(side * 0.12 * left)
            ..rotateY(side * 1.4 * left),
          child: child,
        );
      },
    );
  }
}
