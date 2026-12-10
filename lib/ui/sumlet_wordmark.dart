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

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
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
