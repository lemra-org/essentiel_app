import 'package:material_ui/material_ui.dart';

/// Colours shared with the landing page
const ink = Color(0xFF1D1A2B);
const muted = Color(0xFF5D586B);

/// The ink of filled buttons on a black background, where white would glare
const inkOnBlack = Color(0xFF5E548E);
const paper = Color(0xFFFFFAF2);
const rainbow = [
  Color(0xFFF7B900),
  Color(0xFF97205E),
  Color(0xFF12A0FF),
  Color(0xFF62D739),
  Color(0xFFED2910),
];

/// Contrast ratio between two opaque colours, as defined by WCAG
double contrast(Color a, Color b) {
  final first = a.computeLuminance(), second = b.computeLuminance();
  return first > second
      ? (first + 0.05) / (second + 0.05)
      : (second + 0.05) / (first + 0.05);
}

/// [color], darkened or lightened as much as needed to be read on [background].
/// Category colours come from the sheet, so any colour must do.
Color readableOn(Color color, Color background) {
  final towards = background.computeLuminance() > 0.5
      ? Colors.black
      : Colors.white;
  var result = color;
  for (var t = 0.1; contrast(result, background) < 4.5 && t <= 1; t += 0.1) {
    result = Color.lerp(color, towards, t)!;
  }
  return result;
}

/// The text colour to use on a [background] of any category colour
Color textOn(Color background) =>
    contrast(ink, background) >= contrast(Colors.white, background)
    ? ink
    : Colors.white;
