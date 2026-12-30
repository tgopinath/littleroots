import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/engine/activity_engine/activity_screen.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:littleroots/engine/interaction_engine/board.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Works every tray-and-pieces activity to the end with a finger, once by touching and once by dragging.
void main() {
  late Content c;
  setUpAll(() async {
    await loadFonts();
    c = await loadContent();
  });

  for (final (how, size) in [('touch, then touch the place', const Size(390, 844)), ('drag', const Size(1180, 820)), ('drag', const Size(844, 390))]) {
    testWidgets('$how at ${size.width.round()} wide', (t) async {
      screen(t, size);
      final db = (await t.runAsync(() async => memoryDb()))!, bad = <String>[];
      var worked = 0;
      for (final a in c.activities) {
        final lang = a.availableIn('en') ? 'en' : 'ta';
        await t.pumpWidget(host(c, db, ActivityScreen(key: ValueKey(a.id), activity: a), lang: lang));
        await t.pump(const Duration(milliseconds: 300));
        if (find.byType(Board).evaluate().isEmpty) continue;
        final b = t.state<BoardState>(find.byType(Board)), at = t.getTopLeft(find.byType(Board));
        var guard = 0;
        while (!b.logic.ready && guard++ < 60) {
          final m = b.logic.nextMove();
          if (m == null || m.slot == null) break;
          final from = at + b.layout.pieces[m.piece]!.center, slot = b.layout.slots[m.slot]!;
          // A free spot in the place, the way a child would aim beside pieces already there.
          final to = at + (b.logic.contents[m.slot]!.isEmpty ? b.layout.holes[m.slot]!.center : b.logic.spec.type == 'stack' ? Offset(slot.center.dx, b.logic.spec.kind!.endsWith('rods') ? slot.bottom - 6 : slot.top + 6) : slot.bottomCenter - const Offset(0, 6));
          if (how == 'drag') {
            final g = await t.startGesture(from);
            for (var i = 1; i <= 4; i++) {
              await g.moveTo(Offset.lerp(from, to, i / 4)!);
              await t.pump(const Duration(milliseconds: 16));
            }
            await g.up();
          } else {
            await t.tapAt(from);
            await t.pump(const Duration(milliseconds: 300));
            await t.tapAt(to);
          }
          await t.pump(const Duration(milliseconds: 320));
          if (b.logic.slotOf(m.piece) == null) {
            bad.add('${a.id}: ${m.piece} did not reach ${m.slot}');
            break;
          }
        }
        await t.pump(const Duration(milliseconds: 400));
        if (!b.logic.ready) bad.add('${a.id}: not finished');
        if (find.byIcon(Icons.replay_rounded).evaluate().isEmpty) bad.add('${a.id}: no way to repeat');
        worked++;
      }
      await unmount(t, db);
      expect(bad, isEmpty, reason: bad.join('\n'));
      expect(worked, greaterThan(60));
    });
  }

  testWidgets('a piece that does not belong goes back, without a penalty', (t) async {
    screen(t, const Size(390, 844));
    final db = (await t.runAsync(() async => memoryDb()))!, a = c.activity('sensorial.geometric_cabinet')!;
    await t.pumpWidget(host(c, db, ActivityScreen(activity: a)));
    await t.pump(const Duration(milliseconds: 300));
    final b = t.state<BoardState>(find.byType(Board)), at = t.getTopLeft(find.byType(Board)), m = b.logic.nextMove()!;
    final wrong = b.logic.spec.slots.firstWhere((s) => s.id != m.slot).id;
    final g = await t.startGesture(at + b.layout.pieces[m.piece]!.center);
    await g.moveTo(at + b.layout.slots[wrong]!.center);
    await t.pump();
    await g.up();
    await t.pump(const Duration(milliseconds: 400));
    expect(b.logic.slotOf(m.piece), isNull);
    await unmount(t, db);
  });
}
