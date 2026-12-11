import 'package:flutter/material.dart';

/// The Sumlet name, one letter for each icon-tile hue.
///
/// Order is mint, sky, peach, lilac, then mint and sky again. The raw
/// tile fills disappear on the cream field, so each hue is darkened
/// along that same color until the letter stays readable on #FFF4CC.
class SumletWordmark extends StatelessWidget {
  const SumletWordmark({super.key});

  static const mint = Color(0xFF02886A);
  static const sky = Color(0xFF2480AC);
  static const peach = Color(0xFFB76130);
  static const lilac = Color(0xFF8869B7);

  static const colors = <Color>[mint, sky, peach, lilac, mint, sky];

  static const name = 'Sumlet';

  /// Matches the splash wordmark: a 200×80 image whose letters are 42px tall.
  /// Source Sans 3 Semibold draws that ink height at 58px.
  static const splashSize = 58.0;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Source Sans 3',
      fontSize: splashSize,
      height: 80 / splashSize,
      fontWeight: FontWeight.w600,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < name.length; i++)
            TextSpan(
              text: name[i],
              style: TextStyle(color: colors[i]),
            ),
        ],
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      style: style,
    );
  }
}
