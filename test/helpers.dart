import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/app/app.dart';
import 'package:littleroots/app/state.dart';
import 'package:littleroots/core/privacy/documents.dart';
import 'package:littleroots/core/audio/audio.dart';
import 'package:littleroots/core/database/database.dart';
import 'package:littleroots/core/theme/tokens.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:material_ui/material_ui.dart';

/// Reads assets straight from disk, so tests need no built bundle.
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(File(key).readAsBytesSync());
  @override
  Future<String> loadString(String key, {bool cache = true}) async => utf8.decode(File(key).readAsBytesSync());
}

Content? _content;
Future<Content> loadContent() async => _content ??= await Content.load(DiskBundle());

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

Future<void> loadFonts() async {
  ByteData f(String p) => ByteData.sublistView(File(p).readAsBytesSync());
  final root = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/development/flutter';
  for (final (n, files) in [
    ('Andika', ['assets/fonts/Andika-Regular.ttf', 'assets/fonts/Andika-Bold.ttf']),
    ('NotoSansTamil', ['assets/fonts/NotoSansTamil.ttf']),
    ('NotoSansDevanagari', ['assets/fonts/NotoSansDevanagari.ttf']),
    ('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']),
  ]) {
    final l = FontLoader(n);
    for (final p in files) {
      l.addFont(Future.value(f(p)));
    }
    await l.load();
  }
}

List<Override> overrides(Content c, AppDatabase db, Map<String, String> prefs) =>
    [contentProvider.overrideWithValue(c), dbProvider.overrideWithValue(db), prefsProvider.overrideWith(() => Prefs(prefs)), audioProvider.overrideWithValue(AudioService(enabled: false))];

/// One screen on its own, without a child profile.
Widget host(Content c, AppDatabase db, Widget home, {String lang = 'en', double text = 1, Access access = const Access()}) => ProviderScope(
      overrides: [...overrides(c, db, {'lang': lang}), accessProvider.overrideWithValue(access)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(lang),
        theme: buildTheme(highContrast: access.contrast),
        supportedLocales: const [Locale('en'), Locale('ta'), Locale('hi')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
        home: home,
      ),
    );

Widget app(Content c, AppDatabase db, {Map<String, String> prefs = const {}, List<Override> more = const []}) => ProviderScope(overrides: [...overrides(c, db, prefs), ...more], child: const LittleRootsApp());

Future<void> agree(AppDatabase db) async {
  for (final d in [privacyPolicy, terms]) {
    await db.recordConsent(d.id, d.version);
  }
}

/// Lets database streams, which run in real time, reach the widgets.
Future<void> settle(WidgetTester t, [int n = 4]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 8)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> unmount(WidgetTester t, AppDatabase db) async {
  await t.pumpWidget(const SizedBox());
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
  await t.pump(const Duration(seconds: 3));
  await t.runAsync(() => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}));
}

void screen(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Runs [body] and returns every layout or build error it caused.
Future<List<String>> collectErrors(Future<void> Function() body) async {
  final out = <String>[], old = FlutterError.onError;
  FlutterError.onError = (d) => out.add('${d.exception}'.split('\n').first);
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return out;
}
