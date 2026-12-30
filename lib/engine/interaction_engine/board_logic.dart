import 'dart:math';

import 'face.dart';

class Piece {
  Piece(this.id, this.face, {String? key, this.size = 1, this.value = 0}) : key = key ?? face.key;
  final String id, key;
  final Face face;

  /// Ordering size for stacking materials; value for beads and coins.
  final int size, value;
}

class Slot {
  Slot(this.id, {this.face, this.label, this.accepts, this.capacity = 1, this.want, this.expect});
  final String id;
  final Face? face;
  final Map<String, String>? label;

  /// Keys that physically fit. Null means anything can be put here.
  final Set<String>? accepts;
  final int capacity;
  final int? want;
  final String? expect;
}

enum Placed { placed, doesNotFit, full }

/// What is on the tray and what counts as finished. No widgets, no scores.
class BoardSpec {
  BoardSpec({required this.type, required this.pieces, required this.slots, this.given = const {}, this.equal = false, this.target, this.kind, this.config = const {}});
  final String type;
  final List<Piece> pieces;
  final List<Slot> slots;

  /// Pieces already in place that stay there: piece id → slot id.
  final Map<String, String> given;
  final bool equal;
  final int? target;
  final String? kind;
  final Map<String, dynamic> config;

  factory BoardSpec.from(String type, Map<String, dynamic> c, {Random? random}) {
    final rnd = random ?? Random(11);
    List<Piece> mix(List<Piece> l) {
      final m = [...l]..shuffle(rnd);
      // Never hand over a row that is already in order.
      if (m.length > 2 && [for (final p in m) p.id].join() == [for (final p in l) p.id].join()) m.add(m.removeAt(0));
      return m;
    }

    var n = 0;
    Piece piece(Object f, {String? key, int size = 1, int value = 0}) => Piece('p${n++}', Face.of(f), key: key, size: size, value: value);
    switch (type) {
      case 'sort':
        final ps = [for (final i in c['items'] as List) piece((i as List)[0] as Object, key: '${i[1]}')];
        return BoardSpec(type: type, config: c, pieces: ps, slots: [
          for (final b in c['bins'] as List) Slot('${b['id']}', face: Face(b['face'] as String), label: (b['label'] as Map).cast<String, String>(), accepts: {'${b['id']}'}, capacity: ps.length),
        ]);
      case 'match':
        final pairs = c['pairs'] as List;
        return BoardSpec(type: type, config: c, kind: c['kind'] as String?, slots: [for (var i = 0; i < pairs.length; i++) Slot('s$i', face: Face.of((pairs[i] as List)[0] as Object), accepts: {'m$i'})], pieces: mix([for (var i = 0; i < pairs.length; i++) piece((pairs[i] as List)[1] as Object, key: 'm$i')]));
      case 'fit':
        final items = [for (final i in c['items'] as List) Face.of(i as Object)];
        return BoardSpec(type: type, config: c, kind: c['kind'] as String, slots: [for (var i = 0; i < items.length; i++) Slot('s$i', face: items[i], accepts: {items[i].key})], pieces: mix([for (final f in items) Piece('p${n++}', f)]));
      case 'sequence':
        final items = [for (final i in c['items'] as List) Face.of(i as Object)], given = (c['given'] as List?)?.cast<int>() ?? const [];
        final ps = [for (final f in items) Piece('p${n++}', f)];
        return BoardSpec(type: type, config: c, slots: [for (var i = 0; i < items.length; i++) Slot('s$i', expect: items[i].key)], pieces: [for (final g in given) ps[g], ...mix([for (var i = 0; i < ps.length; i++) if (!given.contains(i)) ps[i]])], given: {for (final g in given) ps[g].id: 's$g'});
      case 'build':
        final letters = (c['letters'] as List).cast<String>(), given = (c['given'] as List?)?.cast<int>() ?? const [];
        final ps = [for (final l in letters) piece('t:$l')], extra = [for (final l in c['extra'] as List) piece('t:$l')];
        return BoardSpec(type: type, config: c, slots: [for (var i = 0; i < letters.length; i++) Slot('s$i', expect: 't:${letters[i]}|')], pieces: [for (final g in given) ps[g], ...mix([for (var i = 0; i < ps.length; i++) if (!given.contains(i)) ps[i], ...extra])], given: {for (final g in given) ps[g].id: 's$g'});
      case 'stack':
        return BoardSpec(type: type, config: c, kind: c['kind'] as String, slots: [Slot('stack', capacity: 10)], pieces: mix([for (var i = 10; i >= 1; i--) Piece('p$i', Face('stack:${c['kind']}:$i', label: {'en': 'size $i', 'ta': 'அளவு $i', 'hi': 'आकार $i'}), size: i)]));
      case 'count':
        final gs = c['groups'] as List, want = [for (final g in gs) g['n'] as int], total = c['total'] as int? ?? want.fold<int>(0, (a, b) => a + b), single = want.every((w) => w == 1);
        return BoardSpec(type: type, config: c, equal: c['equal'] == true, slots: [for (var i = 0; i < gs.length; i++) Slot('s$i', face: Face((gs[i] as Map)['face'] as String), want: want[i], capacity: single ? 1 : 12)], pieces: [for (var i = 0; i < total; i++) piece(c['supply'] as String)]);
      case 'beads':
        final t = c['target'] as int, coins = c['kind'] == 'coins', ps = <Piece>[];
        if (coins) {
          for (final v in const [10, 5, 5, 2, 2, 1, 1, 1]) {
            if (v <= t) ps.add(piece('coin:$v', value: v));
          }
        } else {
          for (final (name, v) in const [('thousand', 1000), ('hundred', 100), ('ten', 10), ('unit', 1)]) {
            if (v > t) continue;
            for (var i = 0; i < min(9, t ~/ v % 10 + 2); i++) {
              ps.add(piece('b:$name', value: v));
            }
          }
        }
        return BoardSpec(type: type, config: c, kind: coins ? 'coins' : 'beads', target: t, pieces: ps, slots: [Slot('tray', capacity: ps.length, face: c['face'] == null ? null : Face(c['face'] as String))]);
    }
    throw ArgumentError(type);
  }
}

class BoardLogic {
  BoardLogic(this.spec) {
    reset();
  }
  final BoardSpec spec;
  final contents = <String, List<String>>{};
  late final _p = {for (final p in spec.pieces) p.id: p};
  Piece piece(String id) => _p[id]!;

  void reset() {
    contents
      ..clear()
      ..addAll({for (final s in spec.slots) s.id: []});
    spec.given.forEach((p, s) => contents[s]!.add(p));
  }

  String? slotOf(String piece) => contents.entries.where((e) => e.value.contains(piece)).firstOrNull?.key;
  bool fixed(String piece) => spec.given.containsKey(piece);
  Iterable<Piece> get loose => spec.pieces.where((p) => slotOf(p.id) == null);

  Placed place(String piece, String slot, {int? index}) {
    final s = spec.slots.firstWhere((x) => x.id == slot), box = contents[slot]!;
    if (fixed(piece)) return Placed.doesNotFit;
    if (s.accepts != null && !s.accepts!.contains(_p[piece]!.key)) return Placed.doesNotFit;
    final here = box.contains(piece);
    if (!here && box.length >= s.capacity) {
      // A single place that takes anything lets the newcomer in; the old piece goes back to the tray.
      if (s.accepts != null || s.capacity > 1 || fixed(box.first)) return Placed.full;
      box.clear();
    }
    take(piece);
    box.insert((index ?? box.length).clamp(0, box.length), piece);
    return Placed.placed;
  }

  void take(String piece) {
    if (fixed(piece)) return;
    for (final l in contents.values) {
      l.remove(piece);
    }
  }

  int sum(String slot) => contents[slot]!.fold(0, (a, p) => a + _p[p]!.value);

  bool get ready {
    switch (spec.type) {
      case 'sort' || 'match' || 'fit':
        return loose.isEmpty;
      case 'sequence' || 'build':
        return spec.slots.every((s) => contents[s.id]!.isNotEmpty && _p[contents[s.id]!.first]!.key == s.expect);
      case 'stack':
        final l = [for (final p in contents['stack']!) _p[p]!.size];
        return loose.isEmpty && [for (var i = 1; i < l.length; i++) l[i] < l[i - 1]].every((x) => x);
      case 'count':
        return (!spec.equal || loose.isEmpty) && spec.slots.every((s) => contents[s.id]!.length == s.want);
      case 'beads':
        return sum('tray') == spec.target;
    }
    return false;
  }

  /// Everything is used, yet the material shows it is not settled. A quiet "take another look" may help.
  bool get unsettled => !ready && switch (spec.type) { 'sequence' || 'build' => spec.slots.every((s) => contents[s.id]!.isNotEmpty), 'stack' || 'count' => loose.isEmpty, 'beads' => sum('tray') > spec.target!, _ => false };

  /// The next correct step, used by the demonstration and by tests. A null slot means "take it out".
  ({String piece, String? slot})? nextMove() {
    if (ready) return null;
    ({String piece, String? slot}) out(String p) => (piece: p, slot: null);
    switch (spec.type) {
      case 'sort' || 'match' || 'fit':
        final p = loose.first;
        return (piece: p.id, slot: spec.slots.firstWhere((s) => s.accepts!.contains(p.key) && contents[s.id]!.length < s.capacity).id);
      case 'sequence' || 'build':
        bool right(Slot s) => contents[s.id]!.isNotEmpty && _p[contents[s.id]!.first]!.key == s.expect;
        final s = spec.slots.firstWhere((s) => !right(s));
        final settled = {for (final x in spec.slots) if (right(x)) contents[x.id]!.first};
        return (piece: spec.pieces.firstWhere((p) => p.key == s.expect && !settled.contains(p.id)).id, slot: s.id);
      case 'stack':
        final l = contents['stack']!;
        for (var i = 0; i < l.length; i++) {
          if (_p[l[i]]!.size != 10 - i) return out(l[i]);
        }
        return (piece: 'p${10 - l.length}', slot: 'stack');
      case 'count':
        for (final s in spec.slots) {
          if (contents[s.id]!.length > s.want!) return out(contents[s.id]!.last);
        }
        return (piece: loose.first.id, slot: spec.slots.firstWhere((s) => contents[s.id]!.length < s.want!).id);
      case 'beads':
        final left = spec.target! - sum('tray');
        if (left < 0) return out(contents['tray']!.last);
        final fit = loose.where((p) => p.value <= left).toList()..sort((a, b) => b.value.compareTo(a.value));
        return fit.isEmpty ? out(contents['tray']!.last) : (piece: fit.first.id, slot: 'tray');
    }
    return null;
  }
}
