import 'dart:math' as math;
import 'dart:ui';

import '../activity_engine/content.dart';
import 'board_logic.dart';
import 'face.dart';

/// Where everything sits for a given size. Recomputed on every change, so rotation and tablets need no special cases.
class BoardLayout {
  final slots = <String, Rect>{}, holes = <String, Rect>{}, pieces = <String, Rect>{};
  Rect supply = Rect.zero;
  double unit = 1;

  static BoardLayout of(BoardLogic logic, Size size, {bool left = false, Content? content}) {
    final o = BoardLayout(), spec = logic.spec, wide = size.width > size.height;
    final loose = [for (final p in spec.pieces) if (!logic.fixed(p.id)) p];

    // Splits the tray: places first, loose pieces nearest the hand.
    (Rect, Rect) split(double places, {bool? side}) {
      if (side ?? wide) {
        final w = size.width * places - 8;
        final a = Rect.fromLTWH(left ? 0 : size.width - w, 0, w, size.height);
        return (a, Rect.fromLTWH(left ? w + 16 : 0, 0, size.width - w - 16, size.height));
      }
      final h = size.height * places - 6;
      return (Rect.fromLTWH(0, 0, size.width, h), Rect.fromLTWH(0, h + 12, size.width, size.height - h - 12));
    }

    void home(Rect r, {double max = 150, double aspect = 1}) {
      o.supply = r;
      final parts = (spec.config['split'] as List?)?.cast<int>(), small = ((spec.config['scale'] as num?) ?? 1).toDouble();
      var g = gridIn(r.deflate(4), loose.length, aspect, max: max);
      final all = [for (final p in spec.pieces) p.id];
      if (parts != null && parts.reduce((a, b) => a + b) == all.length) {
        // Two groups lie apart until the child brings them together.
        final w = (r.width - 28) / 2, a = gridIn(Rect.fromLTWH(r.left, r.top, w, r.height).deflate(4), parts[0], aspect, max: max), b = gridIn(Rect.fromLTWH(r.right - w, r.top, w, r.height).deflate(4), parts[1], aspect, max: max);
        final homes = [...a, ...b], side = math.min(a.first.width, b.first.width);
        g = [for (final p in loose) Rect.fromCenter(center: homes[all.indexOf(p.id)].center, width: side, height: side)];
      }
      for (var i = 0; i < loose.length; i++) {
        o.pieces[loose[i].id] = Rect.fromCenter(center: g[i].center, width: g[i].width * .9 * small, height: g[i].height * .9 * small);
      }
    }

    void fill(Slot s, Rect hole, {int least = 1}) {
      o.holes[s.id] = hole;
      final c = logic.contents[s.id]!;
      final g = gridIn(hole, math.max(s.capacity == 1 ? 1 : c.length, least), 1), small = ((spec.config['scale'] as num?) ?? 1) * .92;
      for (var i = 0; i < c.length; i++) {
        o.pieces[c[i]] = Rect.fromCenter(center: g[i].center, width: g[i].width * small, height: g[i].height * small);
      }
    }

    switch (spec.type) {
      case 'stack':
        _stack(o, logic, size, wide, left);
      case 'fit' when spec.kind == 'map':
        final (a, b) = split(wide ? .7 : .5);
        final asp = content?.mapAspect ?? 2.05, w = math.min(a.width, a.height * asp), m = Rect.fromCenter(center: a.center, width: w, height: w / asp);
        home(b, max: 130);
        for (final s in spec.slots) {
          final c = continentBounds(content!.continents[s.face!.parts[1]]!);
          o.slots[s.id] = Rect.fromLTRB(m.left + c.left * m.width, m.top + c.top * m.height, m.left + c.right * m.width, m.top + c.bottom * m.height);
          o.holes[s.id] = o.slots[s.id]!;
          for (final p in logic.contents[s.id]!) {
            o.pieces[p] = o.slots[s.id]!;
          }
        }
      case 'match' when spec.kind == 'ten':
        // Two rods end to end fill the row exactly when they make ten.
        final (a, b) = split(wide ? .6 : .6);
        final u = math.min((a.width - 12) / 10, wide ? (b.width - 8) / 5 : 200.0), row = a.height / spec.slots.length, h = math.min(u * 1.2, row * .7);
        int rod(Face f) => int.parse(f.parts[1]);
        o.unit = u;
        o.supply = b;
        for (var i = 0; i < spec.slots.length; i++) {
          final s = spec.slots[i], n = rod(s.face!), r = Rect.fromLTWH(a.center.dx - u * 5, a.top + row * (i + .5) - h / 2, u * 10, h);
          o.slots[s.id] = r;
          o.holes[s.id] = Rect.fromLTRB(r.left + n * u, r.top, r.right, r.bottom);
          for (final p in logic.contents[s.id]!) {
            o.pieces[p] = Rect.fromLTWH(r.left + n * u, r.top, rod(logic.piece(p).face) * u, h);
          }
        }
        final lr = b.height / spec.pieces.length;
        for (final (i, p) in spec.pieces.indexed) {
          final w = rod(p.face) * u;
          if (loose.contains(p)) o.pieces[p.id] = Rect.fromLTWH(b.left + (b.width - w) * (.2 + .6 * ((i * 7) % 10) / 10), b.top + lr * (i + .5) - math.min(h, lr * .8) / 2, w, math.min(h, lr * .8));
        }
      default:
        final n = spec.slots.length, single = spec.type == 'count' && spec.slots.every((s) => s.want == 1);
        final (double part, double aspect, double max) = switch (spec.type) {
          'sort' => (.5, n > 2 ? .8 : .9, 300),
          'match' => (wide ? .62 : .64, 2.05, 300),
          'fit' => (.54, 1, 190),
          'sequence' => (.5, 1, 170),
          'build' => (.6, 1, 150),
          'beads' => (.52, wide ? 1.0 : 1.7, 900),
          _ => (single ? .56 : .62, single ? 1 : n == 1 ? 1.1 : .72, single ? 180 : 320),
        };
        var (a, b) = split(part);
        if (spec.type == 'build') {
          // The picture stands above the word.
          final ph = a.height * .5;
          o.slots['picture'] = Rect.fromLTWH(a.left, a.top, a.width, ph).deflate(6);
          a = Rect.fromLTRB(a.left, a.top + ph, a.right, a.bottom);
        }
        home(b, max: switch (spec.type) { 'sequence' => 150, 'count' => 96, 'beads' => 150, _ => 140 });
        final g = gridIn(a.deflate(2), n, aspect, max: max);
        for (var i = 0; i < n; i++) {
          final s = spec.slots[i], r = g[i].deflate(4);
          o.slots[s.id] = r;
          final hole = switch (spec.type) {
            'sort' => Rect.fromLTRB(r.left + 8, r.top + r.height * .42, r.right - 8, r.bottom - 8),
            'match' => Rect.fromLTWH(left ? r.left : r.right - r.height, r.top, r.height, r.height).deflate(r.height * .05),
            'beads' => Rect.fromLTRB(r.left + 10, r.top + math.min(74, r.height * .32), r.right - 10, r.bottom - 10),
            'count' when single => Rect.fromCenter(center: r.center, width: r.width * .62, height: r.height * .62),
            'count' => Rect.fromLTRB(r.left + 8, r.top + r.height * .36, r.right - 8, r.bottom - 8),
            _ => r.deflate(r.width * .05),
          };
          fill(s, hole, least: spec.type == 'sort' ? 4 : spec.type == 'count' && !single ? 4 : spec.type == 'beads' ? 6 : 1);
        }
    }
    return o;
  }

  /// Size of a stacking piece in material units.
  static Size units(String kind, int n) => switch (kind) {
        'pink_tower' => Size(n * 1.0, n * 1.0), // 1–10 cm cubes
        'brown_stair' => Size(16, n * 1.0), // constant length, 1–10 cm thick
        _ => Size(n * 1.0, .72), // rods: 10–100 cm, constant thickness
      };

  static void _stack(BoardLayout o, BoardLogic logic, Size size, bool wide, bool left) {
    final kind = logic.spec.kind!, rods = kind.endsWith('rods'), box = logic.contents['stack']!;
    final loose = logic.loose.toList();
    if (rods) {
      final h = wide ? size.height : size.height / 2 - 6, w = wide ? size.width / 2 - 8 : size.width;
      final row = h / 10.4, u = (w - 16) / 10;
      o.unit = u;
      final build = Offset(wide && !left ? w + 16 : 0, 0) & Size(w, h);
      final sup = wide ? Offset(left ? w + 16 : 0, 0) & Size(w, h) : Offset(0, h + 12) & Size(w, h);
      o.slots['stack'] = o.holes['stack'] = build;
      o.supply = sup;
      Rect at(Rect r, int i, int n, double indent) => Rect.fromLTWH(r.left + 8 + indent, r.top + (i + .2) * row, n * u, math.min(row * .72, u * .9));
      for (var i = 0; i < box.length; i++) {
        o.pieces[box[i]] = at(build, i, logic.piece(box[i]).size, 0);
      }
      final order = [for (final p in logic.spec.pieces) p.id];
      for (final p in loose) {
        // Loose rods lie at uneven starts so they cannot be compared at a glance.
        final slack = (10 - p.size) * u, i = order.indexOf(p.id);
        o.pieces[p.id] = at(sup, i, p.size, slack * ((i * 7) % 10) / 10);
      }
      return;
    }
    final wide1 = kind == 'pink_tower' ? 12.0 : 17.0;
    var u = math.min((size.height - 12) / 56, size.width / (wide1 * (kind == 'pink_tower' ? 3.2 : 2.2)));
    late Map<String, Rect> packed;
    while (true) {
      final bw = wide1 * u + 12, sup = Rect.fromLTWH(left ? bw + 12 : 0, 0, size.width - bw - 12, size.height);
      final (m, h) = _pack([for (final p in logic.spec.pieces) (p.id, units(kind, p.size) * u)], sup.width);
      if (h <= sup.height || u < 1.5) {
        packed = {for (final e in m.entries) e.key: e.value.shift(Offset(sup.left, sup.top + math.max(0, (sup.height - h) / 2)))};
        o.supply = sup;
        o.slots['stack'] = o.holes['stack'] = Rect.fromLTWH(left ? 0 : size.width - bw, 0, bw, size.height);
        break;
      }
      u *= .94;
    }
    o.unit = u;
    var y = size.height - 6;
    for (final id in box) {
      final s = units(kind, logic.piece(id).size) * u;
      y -= s.height;
      o.pieces[id] = Rect.fromLTWH(o.slots['stack']!.center.dx - s.width / 2, y, s.width, s.height);
    }
    for (final p in loose) {
      o.pieces[p.id] = packed[p.id]!;
    }
  }

  static (Map<String, Rect>, double) _pack(List<(String, Size)> items, double width) {
    const gap = 12.0;
    final out = <String, Rect>{};
    var x = 0.0, y = 0.0, row = 0.0;
    for (final (id, s) in items) {
      final w = math.max(s.width, 44.0), h = math.max(s.height, 30.0);
      if (x > 0 && x + w > width) (x, y, row) = (0, y + row + gap, 0);
      out[id] = Rect.fromLTWH(x + (w - s.width) / 2, y + (h - s.height) / 2, s.width, s.height);
      x += w + gap;
      row = math.max(row, h);
    }
    return (out, y + row);
  }

  /// Which place a dropped piece means, by nearness and overlap.
  String? hit(Offset centre, Size piece) {
    String? best;
    var d = double.infinity;
    for (final e in slots.entries) {
      if (e.key == 'picture') continue;
      final reach = e.value.inflate(math.max(18, piece.shortestSide * .3));
      final dist = (e.value.center - centre).distance;
      if (reach.contains(centre) && dist < d) (best, d) = (e.key, dist);
    }
    return best;
  }

  /// Where in a stack a dropped piece belongs.
  int stackIndex(BoardLogic l, Offset c, String moving) {
    final box = l.contents['stack']!.where((p) => p != moving).toList();
    final rods = l.spec.kind!.endsWith('rods');
    return box.where((p) => rods ? pieces[p]!.center.dy < c.dy : pieces[p]!.center.dy > c.dy).length;
  }
}
