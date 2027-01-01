import '../../core/lang/words.dart' show Words;

/// Text in every supported language, with English as the fallback.
class Txt {
  const Txt(this.map);
  factory Txt.of(Object? o) => switch (o) {
        final String s => Txt({'en': s}),
        final Map m => Txt({for (final e in m.entries) '${e.key}': '${e.value}'}),
        _ => const Txt({}),
      };
  final Map<String, String> map;
  String call(String lang) => map[lang] ?? (map['en'] == null ? '' : Words.of(lang, map['en']!));
}

class ContentException implements Exception {
  ContentException(this.message);
  final String message;
  @override
  String toString() => 'ContentException: $message';
}

const activityTypes = {'sort', 'match', 'fit', 'sequence', 'stack', 'count', 'build', 'beads', 'trace', 'lesson', 'pour', 'scrub', 'frame', 'draw', 'mix', 'music', 'predict', 'dial', 'scene', 'memory'};
const boardTypes = {'sort', 'match', 'fit', 'sequence', 'stack', 'count', 'build', 'beads'};
const areas = ['practical_life', 'sensorial', 'language', 'mathematics', 'geography', 'science', 'art_music', 'grace_courtesy'];

/// One learning activity, parsed from validated JSON. See docs/07_ACTIVITY_ENGINE.md.
class ActivityDefinition {
  ActivityDefinition._(this.json)
      : id = json['id'] as String,
        area = json['area'] as String,
        order = json['order'] as int,
        title = Txt.of(json['title']),
        say = Txt.of(json['say']),
        objective = json['objective'] as String,
        ages = json['ages'] as String,
        type = json['type'] as String,
        config = (json['config'] as Map).cast<String, dynamic>(),
        correction = json['correction'] as String,
        completion = json['completion'] as String,
        extension = json['extension'] as String,
        safety = json['safety'] as String,
        review = json['review'] as String,
        version = json['version'] as int,
        tier = json['tier'] as String,
        icon = json['icon'] as String?,
        langs = (json['langs'] as List?)?.cast<String>(),
        objects = ((json['assets'] as Map)['objects'] as List).cast<String>(),
        alternatives = (json['alternatives'] as List).cast<String>();

  factory ActivityDefinition.parse(Map<String, dynamic> j) {
    Never bad(String m) => throw ContentException('${j['id']}: $m');
    for (final k in ['id', 'area', 'order', 'title', 'say', 'objective', 'ages', 'materials', 'type', 'config', 'correction', 'demo', 'completion', 'alternatives', 'assets', 'extension', 'safety', 'review', 'version', 'tier']) {
      if (j[k] == null) bad('missing "$k"');
    }
    if (!activityTypes.contains(j['type'])) bad('unknown type "${j['type']}"');
    if (!areas.contains(j['area'])) bad('unknown area "${j['area']}"');
    if (!{'fit', 'visual', 'supply', 'open'}.contains(j['correction'])) bad('unknown correction');
    for (final k in ['title', 'say']) {
      for (final l in ['en', 'ta', 'hi']) {
        if (((j[k] as Map)[l] as String? ?? '').isEmpty) bad('$k has no $l');
      }
    }
    try {
      return ActivityDefinition._(j);
    } on TypeError catch (e) {
      bad('wrong value: $e');
    }
  }

  final Map<String, dynamic> json, config;
  final String id, area, objective, ages, type, correction, completion, extension, safety, review, tier;
  final int order, version;
  final Txt title, say;
  final String? icon;
  final List<String>? langs;
  final List<String> objects, alternatives;

  /// Letter and spelling work has its own words for English, Tamil and Hindi; other languages learn the English ones.
  String wordsLang(String lang) => area == 'language' && (type == 'build' || config['byLang'] != null) && !const {'en', 'ta', 'hi'}.contains(lang) ? 'en' : lang;

  bool availableIn(String lang) => langs == null || langs!.contains(lang);
  (int, int) get ageRange {
    final p = ages.split('-').map(int.parse).toList();
    return (p[0], p[1]);
  }

  Map<String, dynamic> _forLang(String lang) => config['byLang'] == null ? config : ((config['byLang'] as Map)[lang] ?? (config['byLang'] as Map)['en'] as Map).cast<String, dynamic>();

  int rounds(String lang) => (_forLang(lang)['rounds'] as List?)?.length ?? 1;

  /// The setup for one round: shared settings with that round's own on top.
  Map<String, dynamic> round(String lang, int i) {
    final c = _forLang(lang), r = c['rounds'] as List?;
    return r == null ? c : {...c, ...(r[i % r.length] as Map).cast<String, dynamic>()};
  }
}

class RealWorldGuide {
  RealWorldGuide(Map<String, dynamic> j)
      : id = j['id'] as String,
        category = j['category'] as String,
        title = Txt.of(j['title']),
        ages = j['ages'] as String,
        materials = (j['materials'] as List).cast<String>(),
        prepare = j['prepare'] as String,
        demonstrate = j['demonstrate'] as String,
        explore = j['explore'] as String,
        safety = j['safety'] as String,
        supervision = j['supervision'] as String,
        objective = j['objective'] as String,
        followUp = j['followUp'] as String;
  final String id, category, ages, prepare, demonstrate, explore, safety, supervision, objective, followUp;
  final Txt title;
  final List<String> materials;
}

class Story {
  Story(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = Txt.of(j['title']),
        pages = [for (final p in j['pages'] as List) (object: (p as Map)['object'] as String, text: Txt.of(p['text']))];
  final String id;
  final Txt title;
  final List<({String object, Txt text})> pages;
}
