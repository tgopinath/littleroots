import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:littleroots/app/state.dart';
import 'package:littleroots/core/database/database.dart';
import 'package:littleroots/engine/activity_engine/activity_screen.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:littleroots/engine/interaction_engine/board.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

GoRouter router(WidgetTester t) => t.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig! as GoRouter;
String place(WidgetTester t) => router(t).state.uri.path;

class OpenGate extends Gate {
  @override
  bool build() => true;
  @override
  void close() {}
}

const child = ['/classroom', '/explore', '/real', '/peace', '/shelf/practical_life', '/shelf/sensorial', '/shelf/language', '/shelf/mathematics', '/shelf/geography', '/shelf/science', '/shelf/art_music', '/shelf/grace_courtesy', '/activity/practical_life.pour_water', '/guide/pour_cups', '/peace/breathe', '/peace/flower_breath', '/peace/sounds', '/peace/watching', '/peace/feelings', '/peace/stretch', '/peace/silence', '/stories', '/story/seed', '/gallery', '/tour', '/who'];
const grown = ['/gate', '/parent', '/parent/profiles', '/parent/history', '/parent/notes', '/parent/pictures', '/parent/guide', '/parent/print', '/parent/language', '/parent/sound', '/parent/access', '/parent/session', '/parent/content', '/parent/library', '/parent/privacy', '/parent/help', '/parent/policy', '/parent/terms'];

void main() {
  late Content c;
  setUpAll(() async {
    await loadFonts();
    c = await loadContent();
  });

  Future<AppDatabase> start(WidgetTester t, Size size, {bool withChild = true, bool open = false, double text = 1}) async {
    screen(t, size);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final db = (await t.runAsync(() async {
      final db = memoryDb();
      if (withChild) await agree(db);
      if (withChild) await db.addProfile(nickname: 'Anu', avatar: 'elephant', ageGroup: '3-4', language: 'en');
      return db;
    }))!;
    await t.pumpWidget(app(c, db, more: [if (open) gateProvider.overrideWith(OpenGate.new)]));
    await settle(t, 6);
    return db;
  }

  testWidgets('first visit: grown-up sets up, child tours, works, returns; the visit is remembered', (t) async {
    final db = await start(t, const Size(390, 844), withChild: false);
    expect(find.text('Welcome to LittleRoots'), findsOneWidget);
    await t.tap(find.text('Continue'));
    await settle(t, 2);
    // No name, no way on.
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.enterText(find.byType(TextField), 'Anu');
    await settle(t, 1);
    await t.tap(find.text('Continue'));
    await settle(t, 2);
    await t.tap(find.text('Continue'));
    await settle(t, 2);
    // Consent is never ticked in advance.
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.ensureVisible(find.byType(Checkbox));
    await t.tap(find.byType(Checkbox));
    await settle(t, 1);
    await t.tap(find.text('Open the classroom'));
    await settle(t, 6);
    expect(place(t), '/tour');
    router(t).go('/classroom');
    await settle(t, 4);
    await t.tap(find.text('Practical Life'));
    await settle(t, 4);
    await t.tap(find.text('Pouring water'));
    await settle(t, 4);
    expect(find.byType(ActivityScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('bar-return')));
    await settle(t, 6);
    expect(place(t), '/shelf/practical_life');
    final p = (await t.runAsync(() => db.select(db.childProfiles).get()))!.single, s = (await t.runAsync(() => db.select(db.activitySessions).get()))!.single;
    expect((p.nickname, s.activityId, s.profileId), ('Anu', 'practical_life.pour_water', p.id));
    await unmount(t, db);
  });

  testWidgets('a family that accepted older documents sees the new ones first', (t) async {
    screen(t, const Size(390, 844));
    final db = (await t.runAsync(() async {
      final db = memoryDb();
      await db.recordConsent('privacy', '0.0-old');
      await db.addProfile(nickname: 'Anu', avatar: 'elephant', ageGroup: '3-4', language: 'en');
      return db;
    }))!;
    await t.pumpWidget(app(c, db));
    await settle(t, 6);
    expect(place(t), '/changes');
    await t.tap(find.byType(FilledButton));
    await settle(t, 8);
    expect(place(t), '/classroom');
    await unmount(t, db);
  });

  testWidgets('going straight from one activity to another brings its own tray and saves both visits', (t) async {
    final db = await start(t, const Size(390, 844));
    router(t).go('/activity/practical_life.sort_fruit');
    await settle(t, 3);
    expect(t.state<BoardState>(find.byType(Board)).logic.spec.type, 'sort');
    router(t).go('/activity/sensorial.pink_tower');
    await settle(t, 3);
    expect(t.state<BoardState>(find.byType(Board)).logic.spec.kind, 'pink_tower');
    router(t).go('/classroom');
    await settle(t, 4);
    final s = (await t.runAsync(() => db.select(db.activitySessions).get()))!;
    expect({for (final x in s) x.activityId}, {'practical_life.sort_fruit', 'sensorial.pink_tower'});
    await unmount(t, db);
  });

  testWidgets('the gate keeps children out and grown-ups in', (t) async {
    final db = await start(t, const Size(390, 844));
    router(t).go('/parent/privacy');
    await settle(t, 4);
    expect(place(t), '/gate', reason: 'a direct route must not skip the gate');
    await t.enterText(find.byType(TextField), '1');
    await t.tap(find.text('Open'));
    await settle(t, 2);
    expect(place(t), '/gate');
    final q = t.widget<Text>(find.textContaining('Please answer')).data!, w = const ['three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
    final n = [for (final m in RegExp('(${w.join('|')})').allMatches(q)) w.indexOf(m[1]!) + 3];
    await t.enterText(find.byType(TextField), '${n[0] * n[1]}');
    await t.tap(find.text('Open'));
    await settle(t, 4);
    expect(place(t), '/parent');
    router(t).go('/classroom');
    await settle(t, 4);
    router(t).go('/parent');
    await settle(t, 4);
    expect(place(t), '/gate', reason: 'leaving closes the gate');
    await unmount(t, db);
  });

  testWidgets('child screens show no price, purchase, link, settings, score or reward', (t) async {
    final db = await start(t, const Size(390, 844)), bad = <String>[];
    final no = RegExp(r'₹|\bbuy\b|purchase|subscri|unlock|premium|https?:|www\.|settings|\bscore|\bpoints?\b|\bstars?\b earned|well done|correct!|wrong|\blevel\b|streak', caseSensitive: false);
    for (final r in child) {
      router(t).go(r);
      await settle(t, 3);
      for (final e in find.byType(Text).evaluate()) {
        final s = (e.widget as Text).data ?? '';
        if (no.hasMatch(s)) bad.add('$r: $s');
      }
    }
    await unmount(t, db);
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  for (final (name, size, text) in [('phone', const Size(390, 844), 1.0), ('small phone, 200 % text', const Size(360, 640), 2.0), ('phone on its side', const Size(844, 390), 1.0), ('tablet', const Size(1180, 820), 1.0), ('tablet, 200 % text', const Size(820, 1180), 2.0)]) {
    testWidgets('every place opens: $name', (t) async {
      final db = await start(t, size, open: true, text: text), bad = <String>[];
      for (final r in [...child, ...grown]) {
        final e = await collectErrors(() async {
          router(t).go(r);
          await settle(t, 3);
          if (place(t) != r) bad.add('$r went to ${place(t)}');
        });
        bad.addAll(e.map((x) => '$r: $x'));
      }
      await unmount(t, db);
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  }

  testWidgets('touch targets on child screens are at least 48', (t) async {
    final db = await start(t, const Size(390, 844)), h = t.ensureSemantics();
    for (final r in child) {
      router(t).go(r);
      await settle(t, 3);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline), reason: r);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline), reason: r);
    }
    h.dispose();
    await unmount(t, db);
  });
}
