import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/providers.dart';
import 'package:stepmath/app/session.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/data/hive_store.dart';
import 'package:stepmath/domain/catalog.dart';
import 'package:stepmath/pages/speed_pages.dart';

Future<AppController> _boot(HiveAppStore store, Directory directory) async {
  await store.init(path: directory.path);
  final catalog = Catalog.parse(
    await File('assets/tricks/catalog.json').readAsString(),
  );
  final app = AppController(store: store, catalog: catalog);
  await app.boot();
  expect(await app.signInAsGuest(), isNull);
  return app;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('session VIP is not written to the Play subscription flag', () async {
    final directory = await Directory.systemTemp.createTemp(
      'stepmath-session-vip',
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await store.close();
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });
    final app = await _boot(store, directory);
    expect(app.vipOpen, isFalse);
    app.grantSessionVip();
    expect(app.vipOpen, isTrue);
    expect(app.settings.subscriptionActive, isFalse);
    final saved = await store.readSettings();
    expect(saved.subscriptionActive, isFalse);

    final again = AppController(store: store, catalog: app.catalog);
    await again.boot();
    expect(again.settings.subscriptionActive, isFalse);
    expect(again.sessionVip, isFalse);
    expect(again.vipOpen, isFalse);
  });

  testWidgets('eight taps on the break title grant session VIP', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-break-vip'),
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await tester.runAsync(() async {
        await store.close();
        if (directory != null && directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
    });
    tester.platformDispatcher.localeTestValue = const Locale('zh', 'CN');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final app = await tester.runAsync(() => _boot(store, directory!));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: BreakDialog()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('歇一小会儿'), findsOneWidget);
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.text('歇一小会儿'));
      await tester.pump();
    }
    expect(app!.vipOpen, isFalse);
    await tester.tap(find.text('歇一小会儿'));
    await tester.pump();
    expect(app.vipOpen, isTrue);
    expect(app.settings.subscriptionActive, isFalse);
  });
}
