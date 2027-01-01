import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio/audio.dart';
import '../core/database/database.dart';
import '../engine/activity_engine/content.dart';
import '../core/lang/words.dart' hide Text;
import '../engine/activity_engine/definition.dart';

/// Until store products exist every activity is open. Store builds pass --dart-define=LR_FULL_LIBRARY=false.
const kFullLibraryOpen = bool.fromEnvironment('LR_FULL_LIBRARY', defaultValue: true);

final dbProvider = Provider<AppDatabase>((_) => throw UnimplementedError());
final contentProvider = Provider<Content>((_) => throw UnimplementedError());
final audioProvider = Provider<AudioService>((ref) {
  final a = AudioService();
  void apply(Map<String, String> p) {
    double d(String k, double v) => double.tryParse(p[k] ?? '') ?? v;
    a.narration = d('vol.narration', 1);
    a.chosen
      ..clear()
      ..addAll({for (final l in languages.keys) if ((p['tts.$l'] ?? '').isNotEmpty) l: p['tts.$l']!});
    a.effects = d('vol.effects', .7);
    a.ambient = d('vol.ambient', .6);
  }

  ref.listen(prefsProvider, (_, p) => apply(p), fireImmediately: true);
  ref.listen(accessProvider, (_, x) => a.rate = x.rate, fireImmediately: true);
  return a;
});

class Prefs extends Notifier<Map<String, String>> {
  Prefs([this.initial = const {}]);
  final Map<String, String> initial;
  @override
  Map<String, String> build() => initial;
  Future<void> set(String k, String v) async {
    state = {...state, k: v};
    await ref.read(dbProvider).setPref(k, v);
  }
}

final prefsProvider = NotifierProvider<Prefs, Map<String, String>>(Prefs.new);

final profilesProvider = StreamProvider<List<ChildProfile>>((ref) => ref.watch(dbProvider).watchProfiles());

/// The child using the app now.
final profileProvider = Provider<ChildProfile?>((ref) {
  final all = ref.watch(profilesProvider).value ?? const [];
  final id = ref.watch(prefsProvider.select((p) => p['profile']));
  return all.where((p) => p.id == id).firstOrNull ?? all.firstOrNull;
});

/// Access preferences belong to the child, not the device.
class Access {
  const Access({this.labels = false, this.contrast = false, this.still = false, this.left = false, this.rate = .85});
  factory Access.parse(String? s) {
    final j = s == null ? const {} : jsonDecode(s) as Map;
    return Access(labels: j['labels'] == true, contrast: j['contrast'] == true, still: j['still'] == true, left: j['left'] == true, rate: (j['rate'] as num?)?.toDouble() ?? .85);
  }
  final bool labels, contrast, still, left;
  final double rate;
  Access copy({bool? labels, bool? contrast, bool? still, bool? left, double? rate}) =>
      Access(labels: labels ?? this.labels, contrast: contrast ?? this.contrast, still: still ?? this.still, left: left ?? this.left, rate: rate ?? this.rate);
  String encode() => jsonEncode({'labels': labels, 'contrast': contrast, 'still': still, 'left': left, 'rate': rate});
}

final accessProvider = Provider<Access>((ref) => Access.parse(ref.watch(profileProvider)?.access));
final langProvider = Provider<String>((ref) => ref.watch(profileProvider)?.language ?? ref.watch(prefsProvider)['lang'] ?? deviceLanguage());
final trProvider = Provider<String Function(String)>((ref) {
  final c = ref.watch(contentProvider), l = ref.watch(langProvider);
  return (k) => c.strings[l]?[k] ?? (c.strings['en']?[k] == null ? k : Words.of(l, c.strings['en']![k]!));
});

final entitledProvider = StreamProvider<bool>((ref) => ref.watch(dbProvider).watchEntitled());
final fullLibraryProvider = Provider<bool>((ref) => kFullLibraryOpen || (ref.watch(entitledProvider).value ?? false));
final shelfProvider = Provider.family<List<ActivityDefinition>, String>((ref, area) => ref.watch(contentProvider).shelf(area, ref.watch(langProvider), full: ref.watch(fullLibraryProvider)));

final sessionsProvider = StreamProvider<List<ActivitySession>>((ref) {
  final p = ref.watch(profileProvider);
  return p == null ? Stream.value(const []) : ref.watch(dbProvider).watchSessions(p.id);
});
final notesProvider = StreamProvider<List<ParentNote>>((ref) {
  final p = ref.watch(profileProvider);
  return p == null ? Stream.value(const []) : ref.watch(dbProvider).watchNotes(p.id);
});
final creationsProvider = StreamProvider<List<SavedCreation>>((ref) {
  final p = ref.watch(profileProvider);
  return p == null ? Stream.value(const []) : ref.watch(dbProvider).watchCreations(p.id);
});

/// True while the parent area is open. Closes on leaving it and when the app goes to the background.
class Gate extends Notifier<bool> {
  @override
  bool build() => false;
  void open() => state = true;
  void close() => state = false;
}

final gateProvider = NotifierProvider<Gate, bool>(Gate.new);

/// When this visit began, for the optional session reminder.
final visitStartProvider = Provider<DateTime>((_) => DateTime.now());
bool restDue(WidgetRef ref) {
  final m = int.tryParse(ref.read(prefsProvider)['session.minutes'] ?? '') ?? 0;
  return m > 0 && DateTime.now().difference(ref.read(visitStartProvider)).inMinutes >= m;
}

/// Five plain rules a parent can read. No score, no profile of ability, no comparison with anyone.
List<({ActivityDefinition activity, String why})> recommend(Content c, List<ActivitySession> sessions, {required String ageGroup, required String lang, required bool full, int count = 6}) {
  final open = [for (final a in areas) ...c.shelf(a, lang, full: full)];
  final out = <({ActivityDefinition activity, String why})>[];
  void add(ActivityDefinition? a, String why) {
    if (a != null && out.length < count && open.contains(a) && !out.any((o) => o.activity == a)) out.add((activity: a, why: why));
  }

  final times = <String, int>{}, byArea = <String, int>{};
  for (final s in sessions) {
    times[s.activityId] = (times[s.activityId] ?? 0) + 1;
    final a = c.activity(s.activityId);
    if (a != null) byArea[a.area] = (byArea[a.area] ?? 0) + 1;
  }
  final (lo, hi) = switch (ageGroup) { '2-3' => (2, 3), '3-4' => (3, 4), '4-6' => (4, 6), _ => (6, 8) };
  bool fits(ActivityDefinition a) => a.ageRange.$1 <= hi && a.ageRange.$2 >= lo;
  // 1. Something returned to again and again.
  final loved = times.entries.where((e) => e.value >= 2).toList()..sort((a, b) => b.value.compareTo(a.value));
  if (loved.isNotEmpty) add(c.activity(loved.first.key), 'Chosen ${loved.first.value} times');
  // 2. The next material on a shelf the child likes.
  final liked = byArea.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final e in liked.take(2)) {
    add(open.where((a) => a.area == e.key && times[a.id] == null && fits(a)).firstOrNull, 'New on a shelf often visited');
  }
  // 3. Something opened but left early.
  add(c.activity(sessions.where((s) => !s.finished && s.demos == 0).firstOrNull?.activityId ?? ''), 'Opened before');
  // 4. A shelf not visited yet.
  for (final a in areas.where((a) => byArea[a] == null)) {
    add(open.where((x) => x.area == a && fits(x)).firstOrNull, 'From a shelf not visited yet');
  }
  // 5. Anything that suits the age group.
  for (final a in open.where(fits)) {
    add(a, 'Suits this age group');
  }
  return out;
}

Duration motion(WidgetRef ref, BuildContext c, [int ms = 260]) => ref.read(accessProvider).still || MediaQuery.disableAnimationsOf(c) ? Duration.zero : Duration(milliseconds: ms);
