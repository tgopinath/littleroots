import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/core/theme/tokens.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:littleroots/engine/interaction_engine/board_layout.dart';
import 'package:littleroots/engine/interaction_engine/board_logic.dart';
import 'package:flutter/painting.dart';

import '../helpers.dart';

void main() {
  late Content c;
  setUpAll(() async => c = await loadContent());

  for (final (kind, varies) in [('pink_tower', 'both'), ('brown_stair', 'one'), ('red_rods', 'one'), ('number_rods', 'one')]) {
    test('$kind has ten pieces graded 1 to 10 in exact proportion', () {
      final b = BoardLogic(BoardSpec.from('stack', {'kind': kind}));
      expect([for (final p in b.spec.pieces) p.size]..sort(), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      for (var i = 10; i >= 1; i--) {
        b.place('p$i', 'stack');
      }
      expect(b.ready, isTrue);
      final l = BoardLayout.of(b, const Size(1000, 700), left: false, content: c);
      Rect r(int i) => l.pieces['p$i']!;
      final w = r(1).width, h = r(1).height;
      for (var i = 1; i <= 10; i++) {
        final sw = r(i).width / w, sh = r(i).height / h;
        final graded = varies == 'both' ? (sw - i).abs() < .02 && (sh - i).abs() < .02 : (sw - i).abs() < .02 || (sh - i).abs() < .02;
        expect(graded, isTrue, reason: 'piece $i is ${sw.toStringAsFixed(2)} × ${sh.toStringAsFixed(2)} of piece 1');
      }
    });
  }

  test('pink is one colour and the materials do not follow the theme', () {
    expect(MaterialColors.pinkTower, const Color(0xFFE58FA5));
  });

  test('golden beads count in ones, tens, hundreds and thousands', () {
    final b = BoardSpec.from('beads', {'target': 1234});
    expect(b.pieces.map((p) => p.value).toSet(), {1, 10, 100, 1000});
  });

  test('body text reaches 4.5:1 on cream', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
      return x > y ? x / y : y / x;
    }

    expect(contrast(LrColors.ink, LrColors.cream), greaterThan(7));
    expect(contrast(LrColors.inkSoft, LrColors.cream), greaterThan(4.5));
    expect(contrast(const Color(0xFFFFFFFF), LrColors.forest), greaterThan(4.5));
  });
}
