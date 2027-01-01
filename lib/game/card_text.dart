import 'package:material_ui/material_ui.dart';

/// The scrollable part of the open card. A scrollbar stays visible whenever
/// there is more to read, as nothing else would tell.
class ScrollableCardText extends StatefulWidget {
  final Widget child;

  const ScrollableCardText({Key? key, required this.child}) : super(key: key);

  @override
  State<ScrollableCardText> createState() => _ScrollableCardTextState();
}

class _ScrollableCardTextState extends State<ScrollableCardText> {
  // One per card: two are on screen while one replaces the other
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep these scrolls to the card: pull-to-refresh would otherwise take a
    // pull from the top of the text, reload the cards and close this one
    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        thickness: 6.0,
        radius: const Radius.circular(3.0),
        child: ScrollConfiguration(
          // Desktops would add a second scrollbar
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            controller: _controller,
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
