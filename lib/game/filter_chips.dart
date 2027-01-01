import 'package:essentiel/resources/palette.dart';
import 'package:material_ui/material_ui.dart';

/// One category, or group of people, that the players can leave out
class CardFilter {
  const CardFilter(this.name, this.color, {required this.selected});

  final String name;
  final Color color;
  final bool selected;
}

class FilterToggle extends StatelessWidget {
  const FilterToggle({
    super.key,
    required this.filter,
    required this.onPressed,
  });

  final CardFilter filter;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final selected = filter.selected;
    // Selected: filled with its colour and ticked. Left out: a faint outline
    final foreground = selected ? textOn(filter.color) : muted;
    return Semantics(
      toggled: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          backgroundColor: selected ? filter.color : Colors.transparent,
          foregroundColor: foreground,
          side: BorderSide(
            color: selected ? ink : const Color(0xFFB9B3C4),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.check : Icons.circle_outlined,
              size: 18,
              color: selected ? foreground : filter.color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(filter.name, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
