import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/app/state.dart';
import 'package:littleroots/core/database/database.dart';

import '../helpers.dart';

Future<ChildProfile> child(AppDatabase db, String n) async {
  final p = await db.addProfile(nickname: n, avatar: 'owl', ageGroup: '3-4', language: 'en');
  final s = await db.startSession(p.id, 'mathematics.pink');
  await db.updateSession(s, seconds: 90, demos: 1, repeats: 2, finished: true);
  await db.addNote(p.id, 'Chose the jug');
  await db.saveCreation(p.id, 'finger', Uint8List.fromList([1, 2, 3]));
  await db.setStoryPage(p.id, 'seed', 3);
  return p;
}

Future<int> rows(AppDatabase db, String id) async {
  var n = 0;
  for (final t in ['activity_sessions', 'parent_notes', 'saved_creations', 'story_progress']) {
    n += (await db.customSelect("SELECT count(*) c FROM $t WHERE profile_id = '$id'").getSingle()).read<int>('c');
  }
  return n + (await db.customSelect("SELECT count(*) c FROM child_profiles WHERE id = '$id'").getSingle()).read<int>('c');
}

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDb());
  tearDown(() => db.close());

  test('deleting a child leaves no row, and leaves a sibling untouched', () async {
    final a = await child(db, 'Anu'), b = await child(db, 'Ben');
    expect(await rows(db, a.id), 5);
    await db.deleteProfile(a.id);
    expect(await rows(db, a.id), 0);
    expect(await rows(db, b.id), 5);
  });

  test('every table that names a child is covered by the test above', () async {
    final t = await db.customSelect("SELECT m.name FROM sqlite_master m, pragma_table_info(m.name) i WHERE m.type = 'table' AND i.name = 'profile_id' ORDER BY 1").get();
    expect(t.map((r) => r.read<String>('name')), ['activity_sessions', 'parent_notes', 'saved_creations', 'story_progress']);
  });

  test('export holds the whole record of one child only', () async {
    final a = await child(db, 'Anu');
    await child(db, 'Ben');
    final raw = await db.exportProfile(a.id), j = jsonDecode(raw) as Map;
    expect(j['profile']['nickname'], 'Anu');
    expect((j['sessions'] as List).single['repeats'], 2);
    expect((j['notes'] as List).single['body'], 'Chose the jug');
    expect(base64Decode((j['pictures'] as List).single['png'] as String), [1, 2, 3]);
    expect(raw, isNot(contains('Ben')));
  });

  test('settings survive and entitlement follows the store state', () async {
    await db.setPref('voice.on', '1');
    await db.setPref('voice.on', '0');
    expect(await db.allPrefs(), {'voice.on': '0'});
    expect(await db.watchEntitled().first, isFalse);
    await db.setEntitlement('littleroots_yearly', 'active');
    expect(await db.watchEntitled().first, isTrue);
    await db.setEntitlement('littleroots_yearly', 'expired');
    expect(await db.watchEntitled().first, isFalse);
  });

  test('suggestions follow the five rules and clear with the record', () async {
    final c = await loadContent(), p = await db.addProfile(nickname: 'Anu', avatar: 'owl', ageGroup: '3-4', language: 'en');
    final loved = c.shelf('practical_life', 'en').first;
    for (var i = 0; i < 3; i++) {
      final s = await db.startSession(p.id, loved.id);
      await db.updateSession(s, seconds: 60, demos: 0, repeats: 0, finished: true);
    }
    final r = recommend(c, await db.watchSessions(p.id).first, ageGroup: '3-4', lang: 'en', full: true);
    expect(r.first.activity.id, loved.id);
    expect(r.first.why, 'Chosen 3 times');
    expect(r.map((x) => x.activity.id).toSet().length, r.length);
    await db.clearHistory(p.id);
    expect(recommend(c, await db.watchSessions(p.id).first, ageGroup: '3-4', lang: 'en', full: true).any((x) => x.why.startsWith('Chosen')), isFalse);
    // Without the full library nothing locked is ever suggested.
    expect(recommend(c, const [], ageGroup: '6-8', lang: 'en', full: false, count: 50).every((x) => x.activity.tier == 'free'), isTrue);
  });

  test('profile updates keep what was not changed', () async {
    final p = await db.addProfile(nickname: 'Anu', avatar: 'owl', ageGroup: '3-4', language: 'ta');
    await db.updateProfile(p.copyWith(secondLanguage: const Value('en'), access: const Access(left: true, rate: .7).encode()));
    final q = (await db.watchProfiles().first).single;
    expect(q.nickname, 'Anu');
    expect(q.secondLanguage, 'en');
    final a = Access.parse(q.access);
    expect((a.left, a.rate, a.contrast), (true, .7, false));
  });
}
