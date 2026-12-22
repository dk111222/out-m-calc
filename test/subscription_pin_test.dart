import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/providers.dart';
import 'package:stepmath/app/session.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/data/hive_store.dart';
import 'package:stepmath/domain/catalog.dart';
import 'package:stepmath/pages/subscription_page.dart';

Future<AppController> _googleApp(
  HiveAppStore store,
  Directory directory,
) async {
  await store.init(path: directory.path);
  final catalog = Catalog.parse(
    await File('assets/tricks/catalog.json').readAsString(),
  );
  final app = AppController(store: store, catalog: catalog);
  await app.boot();
  expect(await app.signInAsGuest(), isNull);
  app.settings = app.settings.copyWith(
    accountProvider: 'google',
    accountSubject: 'google-sub',
    accountName: 'Ada',
    signedIn: true,
  );
  await store.saveSettings(app.settings);
  return app;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first parent code is hashed into local settings only', () async {
    final directory = await Directory.systemTemp.createTemp(
      'stepmath-pin-store',
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await store.close();
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });
    final app = await _googleApp(store, directory);
    expect(app.settings.parentPinHash, isNull);
    expect(await app.submitPin('2580', again: '2580'), isTrue);
    expect(app.settings.parentPinHash, isNotNull);
    expect(app.settings.pinSalt, isNotNull);
    final saved = await store.readSettings();
    expect(saved.parentPinHash, app.settings.parentPinHash);
    expect(saved.pinSalt, app.settings.pinSalt);
    expect(await app.submitPin('0000'), isFalse);
    expect(await app.submitPin('2580'), isTrue);
  });

  testWidgets('membership page shows plans then asks to set a parent code', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-sub-ui'),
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
    final app = await tester.runAsync(() => _googleApp(store, directory!));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const SubscriptionPage(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('月套餐'), findsOneWidget);
    expect(find.text('年套餐'), findsOneWidget);
    expect(find.text('订阅会员'), findsOneWidget);
    await tester.tap(find.text('订阅会员'));
    await tester.pump();
    expect(find.text('请先设置四位密码。'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('membership page checks the saved parent code before buying', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-sub-check'),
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
    final app = await tester.runAsync(() async {
      final next = await _googleApp(store, directory!);
      expect(await next.submitPin('2580', again: '2580'), isTrue);
      return next;
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const SubscriptionPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('订阅会员'));
    await tester.pump();
    expect(find.text('请输入家长密码。'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
