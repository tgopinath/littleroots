import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import 'router.dart';
import '../core/lang/words.dart' hide Text;
import 'state.dart';

class LittleRootsApp extends ConsumerStatefulWidget {
  const LittleRootsApp({super.key});
  @override
  ConsumerState<LittleRootsApp> createState() => _LittleRootsAppState();
}

class _LittleRootsAppState extends ConsumerState<LittleRootsApp> with WidgetsBindingObserver {
  late final _router = buildRouter(ref);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      ref.read(gateProvider.notifier).close();
      unawaited(ref.read(audioProvider).quiet());
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'LittleRoots',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(highContrast: ref.watch(accessProvider).contrast),
        locale: Locale(Words.current = ref.watch(langProvider)),
        // The room keeps its layout in every language, Arabic too.
        builder: (_, child) => Directionality(textDirection: TextDirection.ltr, child: child!),
        supportedLocales: [for (final l in languages.keys) Locale(l)],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        routerConfig: _router,
      );
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Image.asset('assets/brand/logo.png', width: 160, semanticLabel: 'LittleRoots')));
}
