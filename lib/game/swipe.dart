import 'package:material_ui/material_ui.dart';

/// Swipe left for the next card, right for the previous one
class SwipeArea extends StatefulWidget {
  const SwipeArea({
    super.key,
    required this.onNext,
    required this.onPrevious,
    required this.child,
  });

  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final Widget child;

  @override
  State<SwipeArea> createState() => _SwipeAreaState();
}

class _SwipeAreaState extends State<SwipeArea> {
  double _dragged = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // The empty space around the card counts too
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (details) => _dragged += details.delta.dx,
      onHorizontalDragEnd: (details) {
        // A long enough drag, or a short quick flick
        final flick = (details.primaryVelocity ?? 0).abs() > 300;
        if (_dragged.abs() < (flick ? 10 : 45)) return;
        _dragged < 0 ? widget.onNext() : widget.onPrevious();
      },
      child: widget.child,
    );
  }
}
