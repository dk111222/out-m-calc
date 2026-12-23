import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/app/providers.dart';
import 'package:stepmath/app/session.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/data/hive_store.dart';
import 'package:stepmath/domain/catalog.dart';
import 'package:stepmath/pages/me_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the me page shows VIP next to the account when subscribed', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-me-vip'),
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
      await store.init(path: directory!.path);
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final controller = AppController(store: store, catalog: catalog);
      await controller.boot();
      expect(await controller.signInAsGuest(), isNull);
      controller.settings = controller.settings.copyWith(
        accountProvider: 'google',
        accountSubject: 'google-sub',
        accountName: 'Ada',
        signedIn: true,
        subscriptionActive: false,
      );
      await store.saveSettings(controller.settings);
      return controller;
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: SettingList()),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('账号'), findsOneWidget);
    expect(find.text('VIP'), findsNothing);

    await tester.runAsync(() async {
      await app!.updateSettings(
        app.settings.copyWith(subscriptionActive: true),
      );
    });
    await tester.pump();
    expect(find.text('VIP'), findsOneWidget);
  });
}
