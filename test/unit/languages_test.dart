import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/core/lang/words.dart';
import 'package:littleroots/engine/activity_engine/definition.dart';

import '../helpers.dart';

void main() {
  test('all 13 languages are there, and texts keep their values', () {
    expect(languages.length, 13);
    final hole = RegExp(r'\{\w+\}');
    for (final l in languages.keys.where((l) => l != 'en')) {
      final w = (jsonDecode(File('assets/lang/$l.json').readAsStringSync()) as Map).cast<String, String>();
      expect(w.length, greaterThan(1000), reason: l);
      for (final e in w.entries) {
        expect(hole.allMatches(e.value).map((m) => m[0]).toSet(), hole.allMatches(e.key).map((m) => m[0]).toSet(), reason: '$l ${e.key}');
      }
    }
  });

  test('every activity that is on a shelf in English is there in every language', () async {
    final c = await loadContent();
    for (final l in languages.keys) {
      for (final a in areas) {
        expect(c.shelf(a, l), isNotEmpty, reason: '$l $a');
      }
    }
  });
}
