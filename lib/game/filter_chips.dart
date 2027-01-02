import 'package:essentiel/resources/palette.dart';
import 'package:material_ui/material_ui.dart';

/// What a tap on [name] selects: that filter alone while everything is
/// selected, as the usual wish is to pick one. After that, taps add and remove.
Set<String> tapFilter(Set<String> selected, String name, Set<String> all) =>
    selected.containsAll(all) ? {name} : toggleFilter(selected, name);

/// Adds or removes [name], leaving the others as they are
Set<String> toggleFilter(Set<String> selected, String name) =>
    selected.contains(name)
    ? selected.difference({name})
    : selected.union({name});

// The five essentials, which come first. By name, as the sheet spells them
const _essentials = {
  'evangelisation',
  'formation chretienne',
  'priere',
  'service',
  'vie fraternelle',
};

/// For comparing names in alphabetical order: accents do not count
String _plain(String name) => name
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u');

/// The five essentials, then the other filters, each group in alphabetical order
(List<CardFilter>, List<CardFilter>) groupFilters(List<CardFilter> filters) {
  final sorted = filters.toList()
    ..sort((a, b) => _plain(a.name).compareTo(_plain(b.name)));
  bool essential(CardFilter filter) =>
      _essentials.contains(_plain(filter.name));
  return (
    sorted.where(essential).toList(),
    sorted.where((filter) => !essential(filter)).toList(),
  );
}

/// The line between the two groups, in the five colours
class FilterSeparator extends StatelessWidget {
  const FilterSeparator({super.key, required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final upright = height > width;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: upright ? Alignment.topCenter : Alignment.centerLeft,
          end: upright ? Alignment.bottomCenter : Alignment.centerRight,
          // Each colour in a solid band, as in the bar at the top
          colors: [
            for (final color in rainbow) ...[color, color],
          ],
          stops: [
            for (var i = 0; i < rainbow.length; i++) ...[
              i / rainbow.length,
              (i + 1) / rainbow.length,
            ],
          ],
        ),
      ),
    );
  }
}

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
    this.onLongPress,
  });

  final CardFilter filter;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final selected = filter.selected;
    final scheme = Theme.of(context).colorScheme;
    // Selected: filled with its colour and ticked. Left out: a faint outline
    final foreground = selected
        ? textOn(filter.color)
        : scheme.onSurfaceVariant;
    return Semantics(
      toggled: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        onLongPress: onLongPress,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          backgroundColor: selected ? filter.color : Colors.transparent,
          foregroundColor: foreground,
          side: BorderSide(
            color: selected ? scheme.onSurface : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.check : Icons.circle_outlined,
              size: 18,
              color: selected
                  ? foreground
                  // A dark category colour would vanish into a dark background
                  : scheme.brightness == Brightness.dark
                  ? readableOn(filter.color, scheme.surface)
                  : filter.color,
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
