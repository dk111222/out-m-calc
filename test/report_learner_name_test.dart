import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/providers.dart';
import 'package:stepmath/app/session.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/data/hive_store.dart';
import 'package:stepmath/domain/catalog.dart';
import 'package:stepmath/pages/report_page.dart';
import 'package:stepmath/ui/avatars.dart';

void main() {
  // Hive file I/O does not finish under the fake async clock.
  LiveTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the report page shows the learner name under the avatar',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final directory = await Directory.systemTemp.createTemp(
        'stepmath-report-name',
      );
      final store = HiveAppStore();
      addTearDown(() async {
        await store.close();
        if (directory.existsSync()) directory.deleteSync(recursive: true);
      });
      await store.init(path: directory.path);
      await store.ensureFull();
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(await app.signInAsGuest(), isNull);
      expect(await app.createLearner(name: '小米', grade: '1'), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWith((ref) => app)],
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: const ChildrenReportPage(),
          ),
        ),
      );
      for (var i = 0; i < 20 && find.text('小米').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('小米'), findsOneWidget);
      final name = tester.getRect(find.text('小米'));
      final avatar = tester.getRect(find.byType(ChildAvatar));
      final gradeStyle = tester.widget<Text>(find.text('一年级')).style;
      final streakStyle = tester.widget<Text>(find.text('0天')).style;
      expect(name.width, greaterThan(20));
      expect(name.top, greaterThan(avatar.bottom));
      expect((name.center.dx - avatar.center.dx).abs(), lessThan(1));
      expect(gradeStyle?.fontSize, streakStyle?.fontSize);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
