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
    return Semantics(
      toggled: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          backgroundColor: selected ? Colors.white : Colors.transparent,
          foregroundColor: selected ? ink : muted,
          side: BorderSide(
            color: selected ? ink : const Color(0xFFB9B3C4),
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filter.color,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                filter.name,
                style: TextStyle(
                  fontSize: 16,
                  decoration: selected ? null : TextDecoration.lineThrough,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
