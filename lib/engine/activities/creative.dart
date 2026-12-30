import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../interaction_engine/face.dart';
import 'common.dart';

/// Open creative work. Nothing is judged, nothing is finished until the child says so. Pictures stay on the device.
class DrawActivity extends ActivityBody {
  const DrawActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<DrawActivity> createState() => _DrawState();
}

class _Mark {
  _Mark(this.color, this.width, this.points, {this.stamp, this.turn = 0});
  final Color color;
  final double width, turn;
  final List<Offset> points; // in units of the shorter side, from the centre
  final String? stamp;
}

const _paints = [Color(0xFFB5413A), Color(0xFFDB8038), Color(0xFFE5BE45), Color(0xFF6E9A53), Color(0xFF3F74B4), Color(0xFF75538F), Color(0xFF7A4A2B), Color(0xFF343B32), Color(0xFFFFFFFF)];
const _paintNames = ['red', 'orangec', 'yellow', 'green', 'blue', 'purple', 'brown', 'black', 'white'];

class _DrawState extends ActivityBodyState<DrawActivity> {
  final _key = GlobalKey();
  final marks = <_Mark>[];
  final tiles = <int, Color>{};
  int colour = 4, stamp = 0;
  double turn = 0;
  bool _saved = false;

  String get kind => cfg['kind'] as String;
  bool get stamping => const {'shapes', 'leaf', 'scene'}.contains(kind);
  int get spokes => switch (kind) { 'mirror' => 1, 'rangoli' => 8, _ => 1 };
  static const _shapes = ['circle', 'square', 'triangle', 'rectangle', 'hexagon', 'oval'];
  static const _leaves = ['leaf', 'mapleleaf', 'leaves', 'fallenleaf'];
  List<String> get stamps => switch (kind) { 'shapes' => _shapes, 'leaf' => _leaves, _ => (cfg['stamps'] as List).cast<String>() };

  Offset _u(Offset p, Size s) => (p - s.center(Offset.zero)) / s.shortestSide;

  void _start(Offset p) => setState(() {
        _saved = false;
        ctl.touched();
        ctl.ready = true;
        if (stamping) {
          marks.add(_Mark(_paints[colour], .22, [p], stamp: stamps[stamp], turn: kind == 'leaf' ? marks.length * .7 : turn));
          sound(kind == 'leaf' ? 'paper' : 'place', gain: .5);
        } else {
          marks.add(_Mark(_paints[colour], switch (kind) { 'finger' => .075, 'rangoli' => .012, _ => .018 }, [p]));
        }
      });

  void _tile(Offset p, Size s) {
    const n = 9;
    final k = s.shortestSide / n, o = s.center(Offset.zero) - Offset(k * n / 2, k * n / 2), q = (p - o) / k;
    if (q.dx < 0 || q.dy < 0 || q.dx >= n || q.dy >= n) return;
    setState(() => tiles[q.dy.floor() * n + q.dx.floor()] = _paints[colour]);
    ctl.touched();
    ctl.ready = true;
  }

  Future<void> _save() async {
    final p = ref.read(profileProvider);
    if (p == null || marks.isEmpty && tiles.isEmpty) return;
    final img = await (_key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    await ref.read(dbProvider).saveCreation(p.id, kind, data!.buffer.asUint8List());
    if (mounted) setState(() => _saved = true);
  }

  @override
  Future<void> demo() async {
    final keep = [...marks], keepTiles = {...tiles};
    setState(() {
      marks.clear();
      tiles.clear();
    });
    if (kind == 'mosaic') {
      for (final i in const [30, 31, 32, 40, 49]) {
        setState(() => tiles[i] = _paints[i % 5]);
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
      }
    } else if (stamping) {
      for (var i = 0; i < 3; i++) {
        setState(() => marks.add(_Mark(_paints[i + 2], .22, [Offset(-.25 + i * .25, (i - 1) * .12)], stamp: stamps[i], turn: kind == 'leaf' ? i * .7 : 0)));
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
      }
    } else {
      final m = _Mark(_paints[4], kind == 'finger' ? .075 : .018, []);
      setState(() => marks.add(m));
      for (var i = 0; i <= 50; i++) {
        final t = i / 50;
        setState(() => m.points.add(Offset(.06 + t * .3, math.sin(t * 7) * .16)));
        await Future<void>.delayed(const Duration(milliseconds: 26));
        if (!mounted) return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    if (!mounted) return;
    setState(() {
      marks
        ..clear()
        ..addAll(keep);
      tiles
        ..clear()
        ..addAll(keepTiles);
    });
  }

  @override
  Widget build(BuildContext context) {
    final names = ref.read(contentProvider).names;
    final canvas = RepaintBoundary(
      key: _key,
      child: LayoutBuilder(builder: (_, b) {
        final s = b.biggest, k = s.shortestSide;
        return GestureDetector(
          onPanDown: kind == 'mosaic' ? (d) => _tile(d.localPosition, s) : null,
          onTapDown: stamping ? (d) => _start(_u(d.localPosition, s)) : null,
          onPanStart: stamping || kind == 'mosaic' ? null : (d) => _start(_u(d.localPosition, s)),
          onPanUpdate: (d) {
            if (kind == 'mosaic') return _tile(d.localPosition, s);
            if (marks.isEmpty) return;
            // Stamped pieces can be slid into place; lines simply continue.
            setState(() => stamping ? marks.last.points[0] += d.delta / k : marks.last.points.add(_u(d.localPosition, s)));
          },
          child: Semantics(
            label: '${marks.length + tiles.length}',
            onTap: () => kind == 'mosaic' ? _tile(s.center(Offset.zero), s) : _start(Offset(math.sin(marks.length * 2.4) * .3, math.cos(marks.length * 2.4) * .3)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _PaperPainter(kind, marks, tiles, spokes))),
                if (kind == 'scene' || kind == 'leaf')
                  for (final m in marks)
                    Positioned(
                      left: s.width / 2 + m.points[0].dx * k - m.width * k / 2,
                      top: s.height / 2 + m.points[0].dy * k - m.width * k / 2,
                      width: m.width * k,
                      height: m.width * k,
                      child: IgnorePointer(
                        child: kind == 'leaf'
                            ? Transform.rotate(angle: m.turn, child: Opacity(opacity: .8, child: ColorFiltered(colorFilter: ColorFilter.mode(m.color, BlendMode.srcIn), child: FaceView(Face('o:${m.stamp}')))))
                            : FaceView(Face('o:${m.stamp}')),
                      ),
                    ),
              ]),
            ),
          ),
        );
      }),
    );
    Widget dot(int i) => FocusTap(
          label: names[_paintNames[i]]!(lang),
          radius: 28,
          selected: colour == i,
          onTap: () => setState(() => colour = i),
          child: SizedBox.square(dimension: 56, child: Padding(padding: const EdgeInsets.all(8), child: DecoratedBox(decoration: BoxDecoration(color: _paints[i], shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCDBFA5)))))),
        );
    return Column(children: [
      Expanded(child: canvas),
      const SizedBox(height: 6),
      SizedBox(
        height: 58,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          if (stamping)
            for (var i = 0; i < stamps.length; i++)
              FocusTap(label: names[stamps[i]]!(lang), selected: stamp == i, onTap: () => setState(() => stamp = i), child: SizedBox.square(dimension: 56, child: Padding(padding: const EdgeInsets.all(5), child: FaceView(Face(kind == 'shapes' ? 's:${stamps[i]}:8A8F86' : 'o:${stamps[i]}'))))),
          if (stamping && kind != 'scene') const SizedBox(width: 12),
          if (kind != 'scene')
            for (var i = 0; i < _paints.length; i++) dot(i),
        ]),
      ),
      const SizedBox(height: 6),
      Row(children: [
        for (final (k, ic, f, on) in [
          ('undo', Icons.undo_rounded, () => setState(() => marks.isNotEmpty ? marks.removeLast() : tiles.isNotEmpty ? tiles.remove(tiles.keys.last) : null), true),
          ('clear', Icons.note_add_outlined, () => setState(() {
                marks.clear();
                tiles.clear();
              }), true),
          ('save', _saved ? Icons.check_rounded : Icons.inventory_2_outlined, _save, true),
        ])
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: KidButton(label: tr(k), icon: ic, compact: true, showLabel: MediaQuery.sizeOf(context).width > 430, onTap: on ? f : null))),
      ]),
    ]);
  }
}

class _PaperPainter extends CustomPainter {
  _PaperPainter(this.kind, this.marks, this.tiles, this.spokes) : n = marks.length + tiles.length + (marks.isEmpty ? 0 : marks.last.points.length);
  final String kind;
  final List<_Mark> marks;
  final Map<int, Color> tiles;
  final int spokes, n;
  @override
  void paint(Canvas c, Size s) {
    final k = s.shortestSide, mid = s.center(Offset.zero), dark = kind == 'rangoli';
    c.drawRect(Offset.zero & s, Paint()..color = dark ? const Color(0xFF8A5B44) : const Color(0xFFFFFDF7));
    final guide = Paint()..color = dark ? const Color(0x44FFFFFF) : const Color(0xFFE6DCC8)..strokeWidth = 1.5;
    if (kind == 'scene') {
      c.drawRect(Rect.fromLTRB(0, 0, s.width, s.height * .6), Paint()..color = const Color(0xFFDCE9EE));
      c.drawRect(Rect.fromLTRB(0, s.height * .6, s.width, s.height), Paint()..color = const Color(0xFFC9D6B0));
    }
    if (kind == 'mirror') c.drawLine(Offset(mid.dx, 0), Offset(mid.dx, s.height), guide);
    if (kind == 'rangoli') {
      for (var i = -4; i <= 4; i++) {
        for (var j = -4; j <= 4; j++) {
          if (i.abs() + j.abs() <= 5) c.drawCircle(mid + Offset(i * .1, j * .1) * k, k * .006, Paint()..color = const Color(0x99FFFFFF));
        }
      }
    }
    if (kind == 'mosaic') {
      const m = 9;
      final t = k / m, o = mid - Offset(k / 2, k / 2);
      for (var i = 0; i < m * m; i++) {
        c.drawRRect(RRect.fromRectAndRadius(o + Offset(i % m * t, i ~/ m * t) & Size(t, t), Radius.circular(t * .14)).deflate(t * .04), Paint()..color = tiles[i] ?? const Color(0xFFEFE7D8));
      }
      return;
    }
    if (kind == 'leaf' || kind == 'scene') return;
    for (final m in marks) {
      if (m.stamp != null) {
        c.save();
        c.translate(mid.dx + m.points[0].dx * k, mid.dy + m.points[0].dy * k);
        c.drawPath(shapePath(m.stamp!, Rect.fromCircle(center: Offset.zero, radius: m.width * k / 2)), Paint()..color = m.color);
        c.restore();
        continue;
      }
      final soft = kind == 'finger';
      final p = Paint()
        ..color = soft ? m.color.withValues(alpha: .82) : m.color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = m.width * k;
      final path = Path();
      for (var i = 0; i < m.points.length; i++) {
        final q = m.points[i] * k;
        i == 0 ? path.moveTo(q.dx, q.dy) : path.quadraticBezierTo(m.points[i - 1].dx * k, m.points[i - 1].dy * k, (q.dx + m.points[i - 1].dx * k) / 2, (q.dy + m.points[i - 1].dy * k) / 2);
      }
      if (m.points.length == 1) path.lineTo(m.points[0].dx * k + .1, m.points[0].dy * k);
      for (var i = 0; i < spokes; i++) {
        for (final flip in kind == 'mirror' || kind == 'rangoli' ? const [1.0, -1.0] : const [1.0]) {
          c.save();
          c.translate(mid.dx, mid.dy);
          c.rotate(i * tau / spokes);
          c.scale(flip, 1);
          c.drawPath(path, p);
          c.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PaperPainter o) => true;
}

/// Three primary paints; every drop changes the mixture. Mixing follows pigments, not light: blue and yellow make green.
class MixActivity extends ActivityBody {
  const MixActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<MixActivity> createState() => _MixState();
}

/// Mixes red, yellow, blue and white amounts using the classic painter's (RYB) cube.
Color mixPaint(double r, double y, double b, double w) {
  final m = math.max(r, math.max(y, b));
  if (m == 0) return const Color(0xFFFFFFFF);
  final (a, e, u) = (r / m, y / m, b / m);
  const corners = [Color(0xFFFFFFFF), Color(0xFF2B5EA6), Color(0xFFEFC12D), Color(0xFF4F9148), Color(0xFFC62F2B), Color(0xFF6E4691), Color(0xFFE27A2B), Color(0xFF5B4130)];
  double ch(double Function(Color) f) {
    var s = 0.0;
    for (var i = 0; i < 8; i++) {
      s += f(corners[i]) * (i & 4 > 0 ? a : 1 - a) * (i & 2 > 0 ? e : 1 - e) * (i & 1 > 0 ? u : 1 - u);
    }
    return s;
  }

  final c = Color.from(alpha: 1, red: ch((c) => c.r), green: ch((c) => c.g), blue: ch((c) => c.b));
  return Color.lerp(c, const Color(0xFFFFFFFF), w / (r + y + b + w) * .85)!;
}

class _MixState extends ActivityBodyState<MixActivity> {
  final n = <String, int>{'red': 0, 'yellow': 0, 'blue': 0, 'white': 0};
  static const col = {'red': Color(0xFFC62F2B), 'yellow': Color(0xFFEFC12D), 'blue': Color(0xFF2B5EA6), 'white': Color(0xFFFFFFFF)};
  void _add(String k) {
    if (n.values.fold(0, (a, b) => a + b) >= 12) return;
    setState(() => n[k] = n[k]! + 1);
    sound('place', gain: .4);
    ctl.touched();
    ctl.ready = true;
  }

  @override
  Future<void> demo() async {
    final keep = {...n};
    setState(() => n.updateAll((_, _) => 0));
    for (final k in ['yellow', 'blue']) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() => n[k] = 1);
    }
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => n.addAll(keep));
  }

  @override
  Widget build(BuildContext context) {
    final names = ref.read(contentProvider).names, total = n.values.fold(0, (a, b) => a + b);
    final c = mixPaint(n['red']! * 1.0, n['yellow']! * 1.0, n['blue']! * 1.0, n['white']! * 1.0);
    return Column(children: [
      Expanded(
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFF4EFE4), border: Border.all(color: const Color(0xFFDDD0B8), width: 10)),
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: total == 0 ? .05 : .35 + .045 * total,
                  heightFactor: total == 0 ? .05 : .35 + .045 * total,
                  child: AnimatedContainer(duration: ms(500), decoration: BoxDecoration(shape: BoxShape.circle, color: total == 0 ? const Color(0x00FFFFFF) : c, border: n['white'] == total && total > 0 ? Border.all(color: const Color(0xFFDDD0B8)) : null)),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final k in col.keys)
          FocusTap(
            label: '${names[k]!(lang)} ${n[k]}',
            radius: 40,
            onTap: () => _add(k),
            child: SizedBox(
              width: 72,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 64, height: 64, decoration: BoxDecoration(color: col[k], shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCDBFA5), width: 2))),
                SizedBox(width: 76, child: FittedBox(fit: BoxFit.scaleDown, child: Text(names[k]!(lang), maxLines: 1))),
              ]),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      KidButton(label: tr('clear'), icon: Icons.replay_rounded, onTap: () => setState(() => n.updateAll((_, _) => 0))),
    ]);
  }
}

/// Instruments that answer the moment they are touched, several fingers at once.
class MusicActivity extends ActivityBody {
  const MusicActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<MusicActivity> createState() => _MusicState();
}

class _MusicState extends ActivityBodyState<MusicActivity> {
  String get kind => cfg['kind'] as String;
  int? _lit;
  final grid = List.generate(8, (_) => <int>{});
  bool _playing = false;
  static const bars = [Color(0xFFB9574A), Color(0xFFD98B4B), Color(0xFFDDB94F), Color(0xFF9DB05A), Color(0xFF6E9A6B), Color(0xFF6A94AE), Color(0xFF6B78A8), Color(0xFF8F6C9E)];

  void _hit(int i, String s) {
    sound(s, gain: 1.2);
    setState(() => _lit = i);
    ctl.touched();
    ctl.ready = true;
    Timer(const Duration(milliseconds: 160), () => mounted && _lit == i ? setState(() => _lit = null) : null);
  }

  Future<void> _playGrid() async {
    if (_playing) return setState(() => _playing = false);
    setState(() => _playing = true);
    for (var c = 0; c < 8 && _playing && mounted; c++) {
      setState(() => _lit = c);
      for (final r in grid[c]) {
        sound('x$r');
      }
      await Future<void>.delayed(const Duration(milliseconds: 420));
    }
    if (mounted) {
      setState(() {
        _playing = false;
        _lit = null;
      });
    }
  }

  @override
  Future<void> demo() async {
    if (kind == 'melody') {
      final keep = [for (final g in grid) {...g}];
      setState(() {
        for (var i = 0; i < 8; i++) {
          grid[i]..clear()..add(const [0, 2, 4, 2, 0, 2, 4, 7][i]);
        }
      });
      await _playGrid();
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < 8; i++) {
          grid[i]..clear()..addAll(keep[i]);
        }
      });
      return;
    }
    for (final i in kind == 'drums' ? const [0, 1, 1, 0] : const [0, 2, 4]) {
      if (!mounted) return;
      sound(kind == 'drums' ? _drums[i].$2 : kind == 'piano' ? 'p${i * 2}' : 'x$i');
      setState(() => _lit = kind == 'piano' ? i * 2 : i);
      await Future<void>.delayed(const Duration(milliseconds: 520));
    }
    if (mounted) setState(() => _lit = null);
  }

  static const _drums = [('longdrum', 'tabla_lo'), ('longdrum', 'tabla_hi'), ('drum', 'drum_loud'), ('bell', 'bell_loud')];

  @override
  Widget build(BuildContext context) => switch (kind) {
        'xylophone' => LayoutBuilder(builder: (_, b) {
            final w = b.maxWidth / 8;
            return Row(children: [
              for (var i = 0; i < 8; i++)
                SizedBox(
                  width: w,
                  child: Center(
                    child: FractionallySizedBox(
                      heightFactor: .95 - i * .06,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: w * .06),
                        child: FocusTap(
                          label: 'C D E F G A B C'.split(' ')[i],
                          onDown: true,
                          radius: 10,
                          onTap: () => _hit(i, 'x$i'),
                          child: AnimatedContainer(
                            duration: ms(120),
                            decoration: BoxDecoration(color: Color.lerp(bars[i], Colors.white, _lit == i ? .3 : 0), borderRadius: BorderRadius.circular(10)),
                            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var k = 0; k < 2; k++) Padding(padding: const EdgeInsets.all(14), child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0x66FFFFFF), shape: BoxShape.circle)))]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ]);
          }),
        'piano' => LayoutBuilder(builder: (_, b) {
            const white = [0, 2, 4, 5, 7, 9, 11, 12], black = {1: 0, 3: 1, 6: 3, 8: 4, 10: 5};
            final w = b.maxWidth / 8, h = math.min(b.maxHeight, 420.0);
            Widget key(int n, Color c, Rect r) => Positioned.fromRect(rect: r, child: FocusTap(label: '${n + 1}', onDown: true, radius: 10, onTap: () => _hit(n, 'p$n'), child: AnimatedContainer(duration: ms(100), decoration: BoxDecoration(color: _lit == n ? LrColors.mustard : c, border: Border.all(color: const Color(0xFF8D8576)), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10))))));
            return Center(
              child: SizedBox(
                height: h,
                child: Stack(children: [
                  for (final (i, n) in white.indexed) key(n, const Color(0xFFFFFDF7), Rect.fromLTWH(i * w, 0, w, h)),
                  for (final e in black.entries) key(e.key, const Color(0xFF3A3630), Rect.fromLTWH((e.value + 1) * w - w * .3, 0, w * .6, h * .58)),
                ]),
              ),
            );
          }),
        'drums' => LayoutBuilder(builder: (_, b) {
            final g = gridIn(Offset.zero & b.biggest, 4, 1, max: 260);
            final names = ref.read(contentProvider).names;
            return Stack(children: [
              for (var i = 0; i < 4; i++)
                Positioned.fromRect(rect: g[i].deflate(8), child: FocusTap(label: '${names[_drums[i].$1]!(lang)} ${i + 1}', onDown: true, radius: 200, onTap: () => _hit(i, _drums[i].$2), child: AnimatedScale(scale: _lit == i ? .95 : 1, duration: ms(80), child: FaceView(Face('o:${_drums[i].$1}'))))),
            ]);
          }),
        _ => Column(children: [
            Expanded(
              child: LayoutBuilder(builder: (_, b) {
                final w = b.maxWidth / 8, h = b.maxHeight / 8;
                return Stack(children: [
                  for (var c = 0; c < 8; c++)
                    for (var r = 0; r < 8; r++)
                      Positioned(
                        left: c * w,
                        top: (7 - r) * h,
                        width: w,
                        height: h,
                        child: FocusTap(
                          label: '${c + 1}, ${'C D E F G A B C'.split(' ')[r]}',
                          selected: false,
                          radius: 10,
                          onTap: () {
                            setState(() => grid[c].contains(r) ? grid[c].remove(r) : grid[c].add(r));
                            if (grid[c].contains(r)) sound('x$r');
                            ctl.touched();
                            ctl.ready = true;
                          },
                          child: Padding(padding: const EdgeInsets.all(2), child: DecoratedBox(decoration: BoxDecoration(color: grid[c].contains(r) ? bars[r] : (_lit == c ? const Color(0xFFE9DFC9) : const Color(0xFFF6F0E3)), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE0D5BF))))),
                        ),
                      ),
                ]);
              }),
            ),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
              KidButton(label: tr(_playing ? 'stop' : 'play'), icon: _playing ? Icons.stop_rounded : Icons.play_arrow_rounded, primary: true, onTap: _playGrid),
              KidButton(label: tr('clear'), icon: Icons.replay_rounded, onTap: () => setState(() {
                    for (final g in grid) {
                      g.clear();
                    }
                  })),
            ]),
          ]),
      };
}
