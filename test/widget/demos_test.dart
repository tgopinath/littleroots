import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/engine/activity_engine/activity_screen.dart';
import 'package:littleroots/engine/interaction_engine/board.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// "Watch" must show something, end by itself, and leave the child's work as it was.
void main() {
  testWidgets('every demonstration runs and ends', (t) async {
    await t.runAsync(loadFonts);
    final c = (await t.runAsync(loadContent))!, db = (await t.runAsync(() async => memoryDb()))!, bad = <String>[];
    screen(t, const Size(390, 844));
    for (final a in c.activities) {
      final errs = await collectErrors(() async {
        await t.pumpWidget(host(c, db, ActivityScreen(key: ValueKey(a.id), activity: a), lang: a.availableIn('en') ? 'en' : 'ta'));
        await t.pump(const Duration(milliseconds: 200));
        final s = t.state<ActivityScreenState>(find.byType(ActivityScreen)), board = find.byType(Board).evaluate().isEmpty ? null : t.state<BoardState>(find.byType(Board));
        String? now() => board?.logic.contents.toString();
        final before = now();
        await t.tap(find.byKey(const ValueKey('bar-watch')));
        await t.pump();
        if (!s.watching) bad.add('${a.id}: nothing to watch');
        var changed = false, ticks = 0;
        while (s.watching && ticks++ < 400) {
          await t.pump(const Duration(milliseconds: 100));
          changed |= now() != before;
        }
        if (s.watching) bad.add('${a.id}: still going after 40 s');
        if (board != null && !changed) bad.add('${a.id}: the board never moved');
        if (now() != before) bad.add('${a.id}: the tray was not put back');
      });
      bad.addAll(errs.map((e) => '${a.id}: $e'));
    }
    await unmount(t, db);
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  testWidgets('leaving during a demonstration is safe', (t) async {
    await t.runAsync(loadFonts);
    final c = (await t.runAsync(loadContent))!, db = (await t.runAsync(() async => memoryDb()))!;
    screen(t, const Size(390, 844));
    final errs = await collectErrors(() async {
      for (final a in c.activities) {
        await t.pumpWidget(host(c, db, ActivityScreen(key: ValueKey(a.id), activity: a), lang: a.availableIn('en') ? 'en' : 'ta'));
        await t.pump(const Duration(milliseconds: 100));
        await t.tap(find.byKey(const ValueKey('bar-watch')));
        await t.pump(const Duration(milliseconds: 900));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 4));
      }
    });
    await unmount(t, db);
    expect(errs, isEmpty, reason: errs.join('\n'));
  });
}
