import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

part 'database.g.dart';

String newId() => const Uuid().v4();

@DriftDatabase(tables: [ChildProfiles, ActivitySessions, ParentNotes, SavedCreations, StoryProgress, Preferences, ContentPacks, SubscriptionEntitlements, ConsentRecords, DataExportHistory])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        // Add `if (from < 2) …` steps here. Never drop a family's records.
        onUpgrade: (m, from, to) async {},
        beforeOpen: (_) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA secure_delete = ON');
        },
      );

  // Profiles
  Stream<List<ChildProfile>> watchProfiles() => (select(childProfiles)..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).watch();
  Future<ChildProfile> addProfile({required String nickname, required String avatar, required String ageGroup, required String language}) =>
      into(childProfiles).insertReturning(ChildProfilesCompanion.insert(id: newId(), nickname: nickname, avatar: avatar, ageGroup: ageGroup, language: language, createdAt: DateTime.now().toUtc()));
  Future<void> updateProfile(ChildProfile p) => update(childProfiles).replace(p);
  Future<void> deleteProfile(String id) => transaction(() async {
        await (delete(childProfiles)..where((t) => t.id.equals(id))).go();
      });

  // Sessions
  Future<String> startSession(String profile, String activity) async {
    final id = newId();
    await into(activitySessions).insert(ActivitySessionsCompanion.insert(id: id, profileId: profile, activityId: activity, startedAt: DateTime.now().toUtc()));
    return id;
  }

  Future<void> updateSession(String id, {required int seconds, required int demos, required int repeats, required bool finished}) => (update(activitySessions)..where((t) => t.id.equals(id)))
      .write(ActivitySessionsCompanion(seconds: Value(seconds), demos: Value(demos), repeats: Value(repeats), finished: Value(finished)));

  Stream<List<ActivitySession>> watchSessions(String profile) => (select(activitySessions)
        ..where((t) => t.profileId.equals(profile))
        ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
        ..limit(600))
      .watch();
  Future<void> clearHistory(String profile) => (delete(activitySessions)..where((t) => t.profileId.equals(profile))).go();

  // Notes
  Stream<List<ParentNote>> watchNotes(String profile) => (select(parentNotes)
        ..where((t) => t.profileId.equals(profile))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
  Future<void> addNote(String profile, String body, {String? activity}) =>
      into(parentNotes).insert(ParentNotesCompanion.insert(id: newId(), profileId: profile, body: body, activityId: Value(activity), createdAt: DateTime.now().toUtc()));
  Future<void> deleteNote(String id) => (delete(parentNotes)..where((t) => t.id.equals(id))).go();

  // Creations
  Stream<List<SavedCreation>> watchCreations(String profile) => (select(savedCreations)
        ..where((t) => t.profileId.equals(profile))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
  Future<void> saveCreation(String profile, String kind, Uint8List png) =>
      into(savedCreations).insert(SavedCreationsCompanion.insert(id: newId(), profileId: profile, kind: kind, png: png, createdAt: DateTime.now().toUtc()));
  Future<void> deleteCreation(String id) => (delete(savedCreations)..where((t) => t.id.equals(id))).go();

  // Stories
  Future<int> storyPage(String profile, String story) async =>
      (await (select(storyProgress)..where((t) => t.profileId.equals(profile) & t.storyId.equals(story))).getSingleOrNull())?.page ?? 0;
  Future<void> setStoryPage(String profile, String story, int page) =>
      into(storyProgress).insertOnConflictUpdate(StoryProgressCompanion.insert(profileId: profile, storyId: story, page: page));

  // Preferences and records
  Future<Map<String, String>> allPrefs() async => {for (final r in await select(preferences).get()) r.key: r.value};
  Future<void> setPref(String k, String v) => into(preferences).insertOnConflictUpdate(PreferencesCompanion.insert(key: k, value: v));
  Future<void> recordConsent(String document, String version) =>
      into(consentRecords).insert(ConsentRecordsCompanion.insert(id: newId(), document: document, version: version, acceptedAt: DateTime.now().toUtc()));
  Future<bool> hasConsent(String document, String version) async =>
      (await (select(consentRecords)..where((t) => t.document.equals(document) & t.version.equals(version))..limit(1)).get()).isNotEmpty;
  Future<void> setEntitlement(String product, String state) =>
      into(subscriptionEntitlements).insertOnConflictUpdate(SubscriptionEntitlementsCompanion.insert(productId: product, state: state, updatedAt: DateTime.now().toUtc()));
  Stream<bool> watchEntitled() => (select(subscriptionEntitlements)..where((t) => t.state.equals('active'))).watch().map((r) => r.isNotEmpty);

  /// Everything held about one child, as readable JSON. Pictures are included as base64.
  Future<String> exportProfile(String id) async {
    final prof = await (select(childProfiles)..where((t) => t.id.equals(id))).getSingle();
    final out = {
      'format': 'littleroots-export-1',
      'profile': prof.toJson(),
      'sessions': [for (final s in await watchSessions(id).first) s.toJson()],
      'notes': [for (final n in await watchNotes(id).first) n.toJson()],
      'pictures': [for (final c in await watchCreations(id).first) {'kind': c.kind, 'createdAt': c.createdAt.toIso8601String(), 'png': base64Encode(c.png)}],
    };
    await into(dataExportHistory).insert(DataExportHistoryCompanion.insert(id: newId(), scope: 'profile', exportedAt: DateTime.now().toUtc()));
    return const JsonEncoder.withIndent('  ').convert(out);
  }
}

/// Opens the encrypted database. The key lives in the Keychain / Keystore.
class DatabaseOpener {
  static const _key = 'lr.db.key';
  static const storage = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));

  static Future<File> _file() async => File(p.join((await getApplicationSupportDirectory()).path, 'littleroots.db'));

  static Future<AppDatabase> open() async {
    var k = await storage.read(key: _key);
    if (k == null) {
      final r = Random.secure();
      k = List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await storage.write(key: _key, value: k);
    }
    final f = await _file();
    final db = AppDatabase(NativeDatabase.createInBackground(f, setup: (raw) {
      raw.execute("PRAGMA hexkey = '$k'");
      raw.select('SELECT count(*) FROM sqlite_master');
    }));
    await db.allPrefs(); // fail here, where the caller can show an error, not later
    return db;
  }

  static Future<void> destroy(AppDatabase? db) async {
    await db?.close();
    final f = await _file();
    for (final s in ['', '-wal', '-shm', '-journal']) {
      final x = File('${f.path}$s');
      if (await x.exists()) await x.delete();
    }
    await storage.deleteAll();
  }
}
