import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import '../../core/lang/words.dart' show Words;
import 'definition.dart';

/// All bundled learning content. Data only: nothing here is ever executed.
class Content {
  Content._();
  final activities = <ActivityDefinition>[];
  final guides = <String, RealWorldGuide>{};
  final stories = <Story>[];
  final names = <String, Txt>{};
  final strokes = <String, List<List<Offset>>>{};
  final continents = <String, List<List<Offset>>>{};
  final parentGuide = <({String title, String kind, List<String> body})>[];
  final strings = <String, Map<String, String>>{};
  final problems = <String>[];
  double mapAspect = 2.05;

  ActivityDefinition? activity(String id) => activities.where((a) => a.id == id).firstOrNull;
  List<ActivityDefinition> shelf(String area, String lang, {bool full = true}) =>
      activities.where((a) => a.area == area && a.availableIn(lang) && (full || a.tier == 'free')).toList()..sort((a, b) => a.order.compareTo(b.order));

  static Future<Content> load(AssetBundle b) async {
    Future<dynamic> j(String p) async => jsonDecode(await b.loadString('assets/$p', cache: false));
    final c = Content._();
    await Words.load(b);
    final (acts, rw, st, ob, sk, co, pg, en, ta, hi) = await (
      j('content/activities.json'), j('content/real_world.json'), j('content/stories.json'), j('content/objects.json'), j('content/strokes.json'),
      j('content/continents.json'), j('content/guide.json'), j('translations/en.json'), //
    ).wait.then((r) async => (r.$1, r.$2, r.$3, r.$4, r.$5, r.$6, r.$7, r.$8, await j('translations/ta.json'), await j('translations/hi.json')));
    c.addActivities((acts as Map).cast<String, dynamic>());
    for (final g in rw['guides'] as List) {
      final x = RealWorldGuide((g as Map).cast<String, dynamic>());
      c.guides[x.id] = x;
    }
    c.stories.addAll([for (final s in st['stories'] as List) Story((s as Map).cast<String, dynamic>())]);
    for (final k in ['objects', 'labels']) {
      (ob[k] as Map).forEach((id, t) => c.names['$id'] = Txt.of(t));
    }
    List<Offset> pts(dynamic l) => [for (final p in l as List) Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())];
    (sk as Map).forEach((k, v) => c.strokes['$k'] = [for (final s in v as List) pts(s)]);
    c.mapAspect = (co['aspect'] as num).toDouble();
    (co['shapes'] as Map).forEach((k, v) => c.continents['$k'] = [for (final s in v as List) pts(s)]);
    c.parentGuide.addAll([for (final g in pg as List) (title: g['title'] as String, kind: g['kind'] as String, body: (g['body'] as List).cast<String>())]);
    c.strings.addAll({'en': (en as Map).cast(), 'ta': (ta as Map).cast(), 'hi': (hi as Map).cast()});
    return c;
  }

  /// Adds activities from a bundled file or a verified pack. A bad item is skipped and reported, never half-loaded.
  void addActivities(Map<String, dynamic> file) {
    if (file['schemaVersion'] != 1) throw ContentException('unsupported schemaVersion ${file['schemaVersion']}');
    for (final a in file['activities'] as List) {
      try {
        final d = ActivityDefinition.parse((a as Map).cast<String, dynamic>());
        if (activity(d.id) != null) throw ContentException('${d.id}: duplicate');
        activities.add(d);
      } on ContentException catch (e) {
        problems.add(e.message);
      }
    }
  }
}

/// A pack is `{manifest: {id, version, sha256}, content: "<json text>"}`. The hash must match before anything is parsed.
({String id, String version, String sha256, Map<String, dynamic> content}) verifyPack(String raw) {
  final Map j;
  try {
    j = jsonDecode(raw) as Map;
  } catch (_) {
    throw ContentException('This is not a content pack.');
  }
  final m = j['manifest'], body = j['content'];
  if (m is! Map || body is! String || m['id'] is! String || m['version'] is! String) throw ContentException('This is not a content pack.');
  final h = sha256.convert(utf8.encode(body)).toString();
  if (h != m['sha256']) throw ContentException('The pack was changed or damaged. It was not installed.');
  return (id: m['id'] as String, version: m['version'] as String, sha256: h, content: (jsonDecode(body) as Map).cast<String, dynamic>());
}
