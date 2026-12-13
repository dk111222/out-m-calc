import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'app/play_restore_hook.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'app/session.dart';
import 'app/theme.dart';
import 'data/device_paths.dart';
import 'data/hive_store.dart';
import 'domain/catalog.dart';
import 'l10n/copy.dart';
import 'ui/add_child_guide.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return buildRouter(ref.read(appProvider));
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  DevicePaths.install();
  // The Android window stays up until this returns. The first Flutter frame
  // is already sign-in or home. The native splash is the only launch screen.
  runApp(await _openApp());
}

Future<Widget> _openApp() async {
  try {
    final store = HiveAppStore();
    final catalogText = rootBundle.loadString('assets/tricks/catalog.json');
    final ready = await Future.wait([
      store.init(),
      catalogText,
    ]).timeout(const Duration(seconds: 12));
    final catalog = Catalog.parse(ready[1] as String);
    final app = AppController(store: store, catalog: catalog);
    await app.boot().timeout(const Duration(seconds: 12));
    return ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        appProvider.overrideWith((ref) => app),
      ],
      child: const SumletApp(),
    );
  } catch (error, stack) {
    debugPrint('$error\n$stack');
    return StartupFailed(message: '$error');
  }
}

class StartupFailed extends StatelessWidget {
  const StartupFailed({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  interfaceLanguageCode(PlatformDispatcher.instance.locale) ==
                          'zh'
                      ? 'Sumlet 打不开。'
                      : 'Sumlet could not open.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(message),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SumletApp extends ConsumerWidget {
  const SumletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final router = ref.watch(routerProvider);
    final mode = switch (app.settings.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: false,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Sumlet',
          debugShowCheckedModeBanner: false,
          localeResolutionCallback: resolveInterfaceLocale,
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            CopyDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: mode,
          routerConfig: router,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final product =
                (media.textScaler.scale(1) * app.settings.textScaleFactor)
                    .clamp(0.85, 1.3);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(product)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(child: child ?? const SizedBox.shrink()),
                  const PlayRestoreHook(),
                  AddChildGuideOverlay(
                    router: router,
                    onOpen: () => router.go(addChildGuideLocation()),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
