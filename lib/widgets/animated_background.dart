import 'package:material_ui/material_ui.dart';
import 'package:simple_animations/simple_animations.dart';

class AnimatedBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tween = MovieTween()
      ..tween(
          'color1',
          ColorTween(begin: Color(0xffD38312), end: Colors.lightBlue.shade900),
          duration: Duration(seconds: 3))
      ..tween('color2',
          ColorTween(begin: Color(0xffA83279), end: Colors.blue.shade600),
          begin: Duration.zero, duration: Duration(seconds: 3));

    return MirrorAnimationBuilder<Movie>(
      tween: tween,
      duration: tween.duration,
      builder: (context, values, child) {
        return Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [values.get('color1'), values.get('color2')])),
        );
      },
    );
  }
}
