import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/theme.dart';

void main() {
  test('dark mint is a green surface, not the light facts-card fill', () {
    final light = buildTheme(Brightness.light).extension<AppColors>()!;
    final dark = buildTheme(Brightness.dark).extension<AppColors>()!;
    expect(light.mint, const Color(0xFFE7F3EA));
    expect(dark.mint, const Color(0xFF24362C));
    expect(
      dark.mint.computeLuminance(),
      lessThan(light.mint.computeLuminance()),
    );
    expect(
      dark.text.computeLuminance(),
      greaterThan(dark.mint.computeLuminance()),
    );
  });
}
