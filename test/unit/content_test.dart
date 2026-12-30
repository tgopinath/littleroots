import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/engine/activity_engine/content.dart';
import 'package:littleroots/engine/activity_engine/definition.dart';
import 'package:littleroots/engine/interaction_engine/board_logic.dart';

import '../helpers.dart';

void main() {
  late Content c;
  setUpAll(() async => c = await loadContent());

  test('every activity validates and none is skipped', () {
    expect(c.problems, isEmpty);
    expect(c.activities.length, greaterThanOrEqualTo(100));
    for (final a in areas) {
      expect(c.shelf(a, 'en'), isNotEmpty, reason: a);
    }
  });

  test('every board activity can be completed by its own demonstration, in every language and round', () {
    for (final a in c.activities.where((a) => boardTypes.contains(a.type))) {
      for (final l in ['en', 'ta', 'hi'].where(a.availableIn)) {
        for (var r = 0; r < a.rounds(l); r++) {
          final logic = BoardLogic(BoardSpec.from(a.type, a.round(l, r)));
          expect(logic.ready, isFalse, reason: '${a.id} $l $r starts complete');
          var steps = 0;
          for (var m = logic.nextMove(); m != null; m = logic.nextMove()) {
            expect(++steps, lessThan(200), reason: '${a.id} $l $r never ends');
            m.slot == null ? logic.take(m.piece) : expect(logic.place(m.piece, m.slot!), Placed.placed, reason: '${a.id} $l $r');
          }
          expect(logic.ready, isTrue, reason: '${a.id} $l $r');
        }
      }
    }
  });

  test('every picture, sound and extension exists', () {
    final missing = <String>{};
    void walk(Object? o) {
      if (o is Map) o.values.forEach(walk);
      if (o is List) o.forEach(walk);
      if (o is String) {
        final m = RegExp(r'^(o|h):([a-z]+)$').firstMatch(o) ?? RegExp(r'^z:[\d.]+:()([a-z]+)$').firstMatch(o);
        if (m != null && !File('assets/objects/${m[2]}.webp').existsSync()) missing.add(o);
        final s = RegExp(r'^a:([a-z_0-9]+)').firstMatch(o);
        if (s != null && !File('assets/audio/${s[1]}.wav').existsSync()) missing.add(o);
      }
    }

    for (final a in c.activities) {
      walk(a.config);
      walk(a.icon);
      if (!c.guides.containsKey(a.extension)) missing.add('${a.id} → ${a.extension}');
    }
    for (final s in c.stories) {
      for (final p in s.pages) {
        walk('o:${p.object}');
      }
    }
    expect(missing, isEmpty);
  });

  test('interface text and child text exist in English, Tamil and Hindi', () {
    final en = c.strings['en']!.keys.toSet();
    for (final l in ['ta', 'hi']) {
      expect(c.strings[l]!.keys.toSet(), en);
      expect(c.strings[l]!.values.where((v) => v.trim().isEmpty), isEmpty);
    }
    for (final t in [...c.names.entries.map((e) => (e.key, e.value)), ...c.guides.values.map((g) => (g.id, g.title)), for (final s in c.stories) ...[(s.id, s.title), for (final p in s.pages) (s.id, p.text)]]) {
      for (final l in ['en', 'ta', 'hi']) {
        expect(t.$2.map[l] ?? '', isNotEmpty, reason: '${t.$1} $l');
      }
    }
  });

  test('children never read a judgement', () {
    final bad = RegExp(r'\b(wrong|fail(ed|ure)?|score|incorrect|mistake|stupid|bad job|good job|genius|winner|loser|IQ|streak|coins? earned|hurry|quick(ly)?!)\b', caseSensitive: false);
    final hits = <String>[];
    void look(String where, String s) {
      if (bad.hasMatch(s)) hits.add('$where: $s');
    }

    c.strings['en']!.forEach(look);
    for (final a in c.activities) {
      look(a.id, a.title('en'));
      look(a.id, a.say('en'));
      if (a.type == 'scene') look(a.id, jsonEncode(a.config));
    }
    for (final s in c.stories) {
      for (final p in s.pages) {
        look(s.id, p.text('en'));
      }
    }
    expect(hits, isEmpty);
  });

  test('at least 60 real-world guides, each complete, each follow-up real', () {
    expect(c.guides.length, greaterThanOrEqualTo(60));
    for (final g in c.guides.values) {
      expect([g.prepare, g.demonstrate, g.explore, g.safety, g.objective].every((s) => s.trim().isNotEmpty), isTrue, reason: g.id);
      expect(g.materials, isNotEmpty, reason: g.id);
      expect({'T', 'N', 'A'}, contains(g.supervision), reason: g.id);
      expect(c.guides, contains(g.followUp), reason: g.id);
      expect(c.strings['en'], contains('c_${g.category}'), reason: g.id);
    }
  });

  test('a damaged item is skipped and reported, the rest still load', () {
    final fresh = c.activities.first.json;
    final before = c.activities.length;
    c.addActivities({'schemaVersion': 1, 'activities': [{...fresh, 'id': 'x.bad', 'type': 'nope'}, fresh]});
    expect(c.activities.length, before);
    expect(c.problems.length, 2);
    c.problems.clear();
    expect(() => c.addActivities({'schemaVersion': 9, 'activities': <Object>[]}), throwsA(isA<ContentException>()));
  });

  test('a content pack is accepted only when its hash matches', () {
    final body = jsonEncode({'schemaVersion': 1, 'activities': <Object>[]});
    String pack(String hash) => jsonEncode({'manifest': {'id': 'p', 'version': '1.0.0', 'sha256': hash}, 'content': body});
    expect(verifyPack(pack(sha256.convert(utf8.encode(body)).toString())).id, 'p');
    expect(() => verifyPack(pack('0' * 64)), throwsA(isA<ContentException>()));
    expect(() => verifyPack('hello'), throwsA(isA<ContentException>()));
    expect(() => verifyPack('{"manifest":1}'), throwsA(isA<ContentException>()));
  });
}
