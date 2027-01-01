import 'dart:convert';
import 'dart:ui' show PlatformDispatcher, TextDirection;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as w;

/// The app's languages. The code keeps its English text; [Words] swaps it for the chosen language when it is shown,
/// using `assets/lang/CODE.json` (English to translation).
const languages = {
  'en': 'English', 'zh': '中文', 'ja': '日本語', 'es': 'Español', 'fr': 'Français', 'de': 'Deutsch', 'pt': 'Português', //
  'ru': 'Русский', 'ar': 'العربية', 'hi': 'हिन्दी', 'ta': 'தமிழ்', 'id': 'Bahasa Indonesia', 'ko': '한국어',
};

/// The device's language when the app has it, else English.
String deviceLanguage() {
  for (final l in PlatformDispatcher.instance.locales) {
    final c = l.languageCode == 'in' ? 'id' : l.languageCode;
    if (languages.containsKey(c)) return c;
  }
  return 'en';
}

class Words {
  Words(this._words) {
    for (final e in _words.entries) {
      if (!e.key.contains('{')) {
        _lower[e.key.toLowerCase()] = e.value;
        continue;
      }
      final lits = e.key.split(_hole), letters = lits.join().replaceAll(RegExp('[^A-Za-z]'), '').length;
      if (lits.length < 2 || letters < 2) continue;
      _patterns.add((lits: lits, word: lits.reduce((a, b) => b.length > a.length ? b : a).trim(), letters: letters, to: e.value, re: RegExp('^${lits.map(RegExp.escape).join('(.*?)')}\$', dotAll: true)));
    }
    _patterns.sort((a, b) => b.letters.compareTo(a.letters));
  }

  static final _all = <String, Words>{};

  /// The language of the interface, for text made outside a widget.
  static String current = 'en';

  static Future<void> load(AssetBundle b) async {
    for (final l in languages.keys) {
      if (l == 'en' || _all.containsKey(l)) continue;
      _all[l] = Words((jsonDecode(await b.loadString('assets/lang/$l.json', cache: false)) as Map).cast());
    }
  }

  /// [en] in [lang]; text without a translation stays as it is.
  static String of(String lang, String en) => _all[lang]?.translate(en) ?? en;
  static String tr(String en) => of(current, en);

  final Map<String, String> _words;
  final _lower = <String, String>{}, _cache = <String, String>{};
  final _patterns = <({List<String> lits, String word, int letters, String to, RegExp re})>[];

  static final _hole = RegExp(r'\{\d+\}'), _letters = RegExp('[A-Za-z]{2}'), _space = RegExp(r'\s+');
  static final _edge = RegExp(r'^([^A-Za-z]*)(.*?)([^A-Za-z)]*)$', dotAll: true);
  static final _dot = RegExp(r'\s*[·|•]\s*'), _separator = RegExp(r'\s*[·|•:/,]\s*|\s+[–—-]\s+|\d[\d.,:%×x]*');

  static String _around(String part, String t) => part.substring(0, part.length - part.trimLeft().length) + t + part.substring(part.trimRight().length);

  String translate(String s) {
    if (s.length > 1500 || !_letters.hasMatch(s)) return s;
    final hit = _cache[s];
    if (hit != null) return hit;
    final one = s.replaceAll(_space, ' ').trim();
    var out = s;
    // Several lines: as one text when it is known, else line by line.
    if (s.contains('\n') && _exact(one) == null) out = s.split('\n').map(translate).join('\n');
    if (out == s) {
      final r = _find(one, 2);
      if (r != null) out = _around(s, r);
    }
    if (_cache.length > 4000) _cache.clear();
    return _cache[s] = out;
  }

  String? _exact(String s) {
    final a = _words[s];
    if (a != null) return a;
    final m = _edge.firstMatch(s);
    if (m != null && m[2]!.isNotEmpty && m[2] != s && _words[m[2]] != null) return m[1]! + _words[m[2]]! + m[3]!;
    if (s.length > 2 && s == s.toUpperCase()) return _lower[s.toLowerCase()]?.toUpperCase();
    return null;
  }

  String? _find(String s, int depth) {
    final e = _exact(s);
    if (e != null) return e;
    for (final p in _patterns) {
      if (!s.contains(p.word)) continue;
      final m = p.re.firstMatch(s);
      if (m == null) continue;
      if (List.generate(m.groupCount, (i) => m[i + 1] ?? '').any(_dot.hasMatch)) continue; // pieces between dots come one by one below
      return p.to.replaceAllMapped(_hole, (h) {
        final i = int.parse(h[0]!.substring(1, h[0]!.length - 1)), v = i + 1 > m.groupCount ? '' : m[i + 1]!;
        if (RegExp(r'[A-Za-z]$').hasMatch(p.lits[i]) && const {'', 's', 'es', 'ies', 'y'}.contains(v)) return '';
        final t = depth > 0 && _letters.hasMatch(v) ? _find(v.trim(), depth - 1) : null;
        return t == null ? v : _around(v, t);
      });
    }
    if (depth > 0 && _dot.hasMatch(s)) {
      var some = false;
      final out = _split(s, _dot).map((part) {
        final t = _letters.hasMatch(part) ? _find(part.trim(), depth - 1) : null;
        if (t == null) return part;
        some = true;
        return _around(part, t);
      }).join();
      if (some) return out;
    }
    final parts = _split(s, _separator);
    if (parts.length < 2) return null;
    var known = false;
    final out = StringBuffer();
    for (final part in parts) {
      if (!RegExp('[A-Za-z]').hasMatch(part)) {
        out.write(part);
        continue;
      }
      final t = _exact(part.trim());
      if (t == null) return null;
      known = true;
      out.write(_around(part, t));
    }
    return known ? '$out' : null;
  }

  static List<String> _split(String s, RegExp by) {
    final out = <String>[];
    var at = 0;
    for (final m in by.allMatches(s)) {
      out..add(s.substring(at, m.start))..add(m[0]!);
      at = m.end;
    }
    return out..add(s.substring(at));
  }
}

/// Text a person typed (a name, a note): shown exactly as written.
typedef TypedText = w.Text;

/// Interface text, written in English in the code and shown in the language of the app.
class Text extends w.StatelessWidget {
  const Text(this.data, {super.key, this.style, this.textAlign, this.textDirection, this.maxLines, this.overflow, this.softWrap, this.textScaler, this.semanticsLabel});
  final String data;
  final w.TextStyle? style;
  final w.TextAlign? textAlign;
  final TextDirection? textDirection;
  final int? maxLines;
  final w.TextOverflow? overflow;
  final bool? softWrap;
  final w.TextScaler? textScaler;
  final String? semanticsLabel;

  @override
  w.Widget build(w.BuildContext context) {
    final l = w.Localizations.maybeLocaleOf(context)?.languageCode ?? Words.current;
    return w.Text(Words.of(l, data), style: style, textAlign: textAlign, textDirection: textDirection, maxLines: maxLines, overflow: overflow, softWrap: softWrap, textScaler: textScaler, semanticsLabel: semanticsLabel == null ? null : Words.of(l, semanticsLabel!));
  }
}
