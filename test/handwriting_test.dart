import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/handwriting_engine.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/ui/handwriting.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a finished stroke replaces the draft with the math result', (
    tester,
  ) async {
    final replaced = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      handwritingChannel,
      (call) async {
        if (call.method == 'open') return null;
        if (call.method == 'recognize') return r'\frac{3}{10}';
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        handwritingChannel,
        null,
      );
      resetHandwritingEngine();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: HandwritingPad(
            prompt: '8 + 7',
            enabled: true,
            height: 240,
            onReplace: replaced.add,
            onSubmit: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(HandwritingPad));
    final gesture = await tester.startGesture(topLeft + const Offset(48, 48));
    await gesture.moveBy(const Offset(70, 16));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(replaced, ['3/10']);
    expect(find.text('没看清，再写一次。'), findsNothing);
  });

  testWidgets('submit clears the ink before the next stroke', (tester) async {
    final submitted = <int>[];
    final strokeCounts = <int>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      handwritingChannel,
      (call) async {
        if (call.method == 'open') return null;
        if (call.method == 'recognize') {
          final body = call.arguments as Map;
          strokeCounts.add((body['strokes'] as List).length);
          return '4';
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        handwritingChannel,
        null,
      );
      resetHandwritingEngine();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: HandwritingPad(
            prompt: '2 + 2',
            enabled: true,
            height: 240,
            onReplace: (_) {},
            onSubmit: () => submitted.add(1),
          ),
        ),
      ),
    );
    await tester.pump();

    final topLeft = tester.getTopLeft(find.byType(HandwritingPad));
    Future<void> draw() async {
      final gesture = await tester.startGesture(topLeft + const Offset(48, 48));
      await gesture.moveBy(const Offset(70, 16));
      await gesture.up();
    }

    await draw();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pump();
    expect(submitted, [1]);
    expect(strokeCounts, [1]);

    await draw();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(strokeCounts, [1, 1]);
  });
}
