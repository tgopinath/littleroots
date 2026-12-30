@Tags(['screenshots'])
library;

// Design-review renders without an emulator. See dart_test.yaml for the command.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:littleroots/app/state.dart';
import 'package:littleroots/engine/activity_engine/activity_screen.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

final out = Platform.environment['LR_SHOTS'] ?? 'build/shots';
final only = Platform.environment['LR_ONLY'];

Future<void> shot(WidgetTester t, String name, {double ratio = 1}) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 50));
  await t.runAsync(() async {
    final b = t.binding.rootElement!.findRenderObject()!;
    RenderRepaintBoundary? r;
    void walk(RenderObject o) => o is RenderRepaintBoundary && r == null ? r = o : o.visitChildren(walk);
    walk(b);
    final im = await r!.toImage(pixelRatio: ratio);
    final f = File('$out/$name.png')..parent.createSync(recursive: true);
    f.writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    im.dispose();
  });
}

Widget framed(Widget w) => RepaintBoundary(child: w);

void main() {
  late Content c;
  setUpAll(() async {
    await loadFonts();
    c = await loadContent();
  });

  for (final (name, size, lang, text) in [('phone', const Size(390, 844), 'en', 1.0), ('land', const Size(844, 390), 'en', 1.0), ('big', const Size(360, 640), 'ta', 2.0), ('tablet', const Size(1180, 820), 'hi', 1.0)]) {
    testWidgets('activities $name', (t) async {
      screen(t, size);
      final db = (await t.runAsync(() async => memoryDb()))!;
      for (final a in c.activities.where((a) => a.availableIn(lang) && (only == null || RegExp(only!).hasMatch(a.id)))) {
        await t.pumpWidget(framed(host(c, db, ActivityScreen(key: ValueKey(a.id), activity: a), lang: lang, text: text)));
        await shot(t, '$name/${a.id}');
      }
      await unmount(t, db);
    });
  }

  for (final (name, size) in [('p', const Size(390, 844)), ('t', const Size(1180, 820))]) {
    testWidgets('welcome $name', (t) async {
      screen(t, size);
      final db = (await t.runAsync(() async => memoryDb()))!;
      await t.pumpWidget(framed(app(c, db)));
      await settle(t, 6);
      await shot(t, 'screens/$name-00-welcome');
      await unmount(t, db);
    });
    testWidgets('screens $name', (t) async {
      screen(t, size);
      final db = (await t.runAsync(() async => memoryDb()))!;
      await t.runAsync(() async {
        await agree(db);
        final p = await db.addProfile(nickname: 'Anu', avatar: 'elephant', ageGroup: '3-4', language: 'en');
        for (final (id, n) in [('practical_life.pour_water', 3), ('sensorial.pink_tower', 1), ('language.name_fruit', 1)]) {
          for (var i = 0; i < n; i++) {
            await db.updateSession(await db.startSession(p.id, id), seconds: 240, demos: 1, repeats: 1, finished: true);
          }
        }
        await db.addNote(p.id, 'Poured water three times, then wiped the tray without being asked.');
      });
      await t.pumpWidget(framed(app(c, db, more: [gateProvider.overrideWith(_Open.new)])));
      await settle(t, 6);
      final go = t.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig! as GoRouter;
      for (final (i, r) in const ['/classroom', '/shelf/practical_life', '/explore', '/real', '/guide/pour_cups', '/peace', '/peace/breathe', '/peace/flower_breath', '/peace/sounds', '/peace/watching', '/peace/feelings', '/peace/stretch', '/peace/silence', '/stories', '/story/seed', '/gallery', '/tour', '/who', '/gate', '/parent', '/parent/profiles', '/parent/history', '/parent/notes', '/parent/guide', '/parent/print', '/parent/language', '/parent/sound', '/parent/access', '/parent/session', '/parent/content', '/parent/privacy', '/parent/help', '/parent/policy'].indexed) {
        go.go(r);
        await settle(t, 4);
        await shot(t, 'screens/$name-${'${i + 1}'.padLeft(2, '0')}${r.replaceAll('/', '-')}');
      }
      await unmount(t, db);
    });
  }

  // Exact sizes the stores ask for: Play phone, iPhone 6.9 inch, iPad 13 inch.
  for (final (name, size, ratio) in [('play-phone-1080x1920', const Size(360, 640), 3.0), ('iphone-1320x2868', const Size(440, 956), 3.0), ('ipad-2064x2752', const Size(1032, 1376), 2.0)]) {
    testWidgets('store $name', (t) async {
      screen(t, size);
      final db = (await t.runAsync(() async {
        final db = memoryDb();
        await agree(db);
        await db.addProfile(nickname: 'Anu', avatar: 'elephant', ageGroup: '3-4', language: 'en');
        return db;
      }))!;
      await t.pumpWidget(framed(app(c, db)));
      await settle(t, 6);
      final go = t.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig! as GoRouter;
      for (final (i, r) in const ['/classroom', '/activity/practical_life.sort_fruit', '/activity/sensorial.pink_tower', '/activity/mathematics.golden_beads', '/real', '/peace'].indexed) {
        go.go(r);
        await settle(t, 4);
        await shot(t, 'store/$name/${i + 1}', ratio: ratio);
      }
      await unmount(t, db);
    });
  }
}

class _Open extends Gate {
  @override
  bool build() => true;
  @override
  void close() {}
}
