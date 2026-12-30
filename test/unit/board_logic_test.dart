import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/core/voice/commands.dart';
import 'package:littleroots/engine/activities/creative.dart';
import 'package:littleroots/engine/interaction_engine/board_logic.dart';

BoardLogic board(String t, Map<String, dynamic> c) => BoardLogic(BoardSpec.from(t, c));

void main() {
  test('a cylinder enters only its own socket', () {
    final b = board('fit', {'kind': 'cylinders', 'items': ['cyl:1', 'cyl:2', 'cyl:3']});
    final two = b.spec.pieces.firstWhere((p) => p.face.spec == 'cyl:2');
    final slot = {for (final s in b.spec.slots) s.face!.spec: s.id};
    expect(b.place(two.id, slot['cyl:1']!), Placed.doesNotFit);
    expect(b.place(two.id, slot['cyl:3']!), Placed.doesNotFit);
    expect(b.contents.values.every((l) => l.isEmpty), isTrue);
    expect(b.place(two.id, slot['cyl:2']!), Placed.placed);
  });

  test('a tower in another order is allowed; it is just not settled', () {
    final b = board('stack', {'kind': 'pink_tower'});
    for (final i in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]) {
      expect(b.place('p$i', 'stack'), Placed.placed);
    }
    expect(b.ready, isFalse);
    expect(b.unsettled, isTrue);
  });

  test('a sequence place takes anything and hands the old piece back', () {
    final b = board('sequence', {'items': ['f:1', 'f:2', 'f:3']});
    final [x, y, ...] = b.spec.pieces;
    b.place(x.id, 's0');
    b.place(y.id, 's0');
    expect(b.slotOf(y.id), 's0');
    expect(b.slotOf(x.id), isNull);
  });

  test('given pieces stay where they are', () {
    final b = board('sequence', {'items': ['f:1', 'f:2', 'f:3'], 'given': [0]});
    final g = b.spec.pieces.firstWhere((p) => p.face.spec == 'f:1');
    b.take(g.id);
    expect(b.slotOf(g.id), 's0');
    expect(b.place(b.spec.pieces.firstWhere((p) => p.id != g.id).id, 's0'), Placed.full);
  });

  test('beads settle only on the exact amount', () {
    final b = board('beads', {'target': 23});
    for (final p in b.spec.pieces.where((p) => p.value == 10).take(3)) {
      b.place(p.id, 'tray');
    }
    expect(b.sum('tray'), 30);
    expect(b.unsettled, isTrue);
    while (!b.ready) {
      final m = b.nextMove()!;
      m.slot == null ? b.take(m.piece) : b.place(m.piece, m.slot!);
    }
    expect(b.sum('tray'), 23);
  });

  test('voice commands from the brief, in three languages', () {
    const cases = {
      'Open maths': VoiceCommand(VoiceAction.area, 'mathematics'),
      'Show me animals.': VoiceCommand(VoiceAction.topic, 'science.habitats'),
      'I want to paint': VoiceCommand(VoiceAction.paint),
      'Read a story': VoiceCommand(VoiceAction.story),
      'Repeat': VoiceCommand(VoiceAction.repeat),
      'Go back': VoiceCommand(VoiceAction.back),
      'stop': VoiceCommand(VoiceAction.stop),
      'Peace corner': VoiceCommand(VoiceAction.peace),
      'கதை சொல்': VoiceCommand(VoiceAction.story),
      'विलंगु': null,
      'कहानी सुनाओ': VoiceCommand(VoiceAction.story),
      'गणित खोलो': VoiceCommand(VoiceAction.area, 'mathematics'),
    };
    cases.forEach((s, want) => expect(parseCommand(s), want, reason: s));
    expect(parseCommand('blue seventeen'), isNull);
  });

  test('paints mix like pigments', () {
    final green = mixPaint(0, 1, 1, 0), orange = mixPaint(1, 1, 0, 0), purple = mixPaint(1, 0, 1, 0);
    expect(green.g, greaterThan(green.r));
    expect(green.g, greaterThan(green.b));
    expect(orange.r > orange.g && orange.g > orange.b, isTrue);
    expect(purple.g < purple.r && purple.g < purple.b, isTrue);
    expect(mixPaint(1, 0, 0, 3).g, greaterThan(mixPaint(1, 0, 0, 0).g));
  });
}
