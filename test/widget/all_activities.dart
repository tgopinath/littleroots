import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/app/state.dart';
import 'package:littleroots/engine/activity_engine/activity_screen.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:littleroots/engine/activity_engine/definition.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Every activity must build without a layout error and keep Return, Listen and Watch large and in place.
void checkAll(String name, Size size, {String lang = 'en', double text = 1, Access access = const Access(), bool allRounds = false}) {
  group(name, () {
    late Content c;
    setUpAll(() async {
      await loadFonts();
      c = await loadContent();
    });
    for (final area in areas) {
      testWidgets(area, (t) async {
        screen(t, size);
        final db = (await t.runAsync(() async => memoryDb()))!, bad = <String>[];
        final bar = <String, Rect>{};
        for (final a in c.shelf(area, lang)) {
          for (var r = 0; r < (allRounds ? a.rounds(lang) : 1); r++) {
            final errs = await collectErrors(() async {
              if (r == 0) {
                await t.pumpWidget(host(c, db, ActivityScreen(key: ValueKey(a.id), activity: a), lang: lang, text: text, access: access));
              } else {
                t.state<ActivityScreenState>(find.byType(ActivityScreen)).nextRound();
              }
              await t.pump(const Duration(milliseconds: 400));
            });
            bad.addAll(errs.map((e) => '${a.id} round $r: $e'));
          }
          for (final b in ['return', 'listen', 'watch']) {
            final rect = t.getRect(find.byKey(ValueKey('bar-$b')));
            if (rect.width < 64 || rect.height < 64) bad.add('${a.id}: $b is ${rect.size}');
            if ((bar[b] ??= rect) != rect) bad.add('${a.id}: $b moved from ${bar[b]} to $rect');
          }
        }
        await unmount(t, db);
        expect(bad, isEmpty, reason: bad.join('\n'));
      });
    }
  });
}
