import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../interaction_engine/face.dart';
import 'common.dart';

/// Tilt to pour. The liquid leaves one vessel and arrives in the other; pouring too much is visible and can be poured back.
class PourActivity extends ActivityBody {
  const PourActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<PourActivity> createState() => _PourState();
}

class _PourState extends ActivityBodyState<PourActivity> with SingleTickerProviderStateMixin {
  double tilt = 0, target = 0;
  bool _demo = false;
  bool get plant => cfg['kind'] == 'plant';
  double get line => (cfg['line'] as num).toDouble();
  final level = ValueNotifier(0.0);
  late final Ticker _t = createTicker(_tick);
  Duration _last = Duration.zero;
  bool _flowing = false;

  void _hold(double t) {
    target = t;
    if (!_t.isActive && (t > 0 || tilt > 0)) {
      _last = Duration.zero;
      _t.start();
    }
  }

  void _tick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1e6;
    _last = d;
    tilt += (target - tilt) * math.min(1, dt * 6);
    final flow = tilt > .35 && level.value < 1 ? (tilt - .35) * .42 : 0.0;
    if ((flow > 0) != _flowing) {
      _flowing = flow > 0;
      _flowing ? ref.read(audioProvider).startLoop('pour', effect: true) : ref.read(audioProvider).stopLoop();
    }
    level.value = math.min(1, level.value + flow * dt);
    if (target == 0 && tilt < .02) {
      tilt = 0;
      _t.stop();
      if (!_demo) {
        ctl.ready = (level.value - line).abs() < .07;
        ctl.hint = level.value > line + .07 ? 'look_again' : null;
      }
    }
    setState(() {});
  }

  @override
  Future<void> demo() async {
    if (_demo) return;
    final saved = level.value;
    setState(() {
      _demo = true;
      level.value = 0;
    });
    _hold(1);
    while (mounted && level.value < line - .03) {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    _hold(0);
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    setState(() {
      level.value = saved;
      _demo = false;
    });
  }

  @override
  void dispose() {
    _t.dispose();
    level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = Expanded(
          child: Semantics(
            label: '${(level.value * 100).round()} %',
            child: GestureDetector(
              onPanUpdate: _demo ? null : (d) => _hold((target + d.delta.dy / 160 + d.delta.dx / 260).clamp(0, 1)),
              onPanEnd: (_) => _hold(0),
              child: CustomPaint(size: Size.infinite, painter: _PourPainter(tilt, level.value, line, plant)),
            ),
          ),
        );
    final buttons = Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: [
          Listener(
            onPointerDown: _demo ? null : (_) => _hold(.85),
            onPointerUp: (_) => _hold(0),
            onPointerCancel: (_) => _hold(0),
            // A keyboard, switch or screen-reader press pours a small amount.
            child: KidButton(label: ref.read(contentProvider).names[plant ? 'wateringcan' : 'jug']!(lang), picture: FaceView(Face(plant ? 'o:wateringcan' : 'o:jug')), onTap: () {
              if (_t.isActive || _demo) return;
              ctl.touched();
              _hold(.8);
              Timer(const Duration(milliseconds: 500), () => mounted ? _hold(0) : null);
            }),
          ),
          KidButton(
              label: tr('again'),
              icon: Icons.replay_rounded,
              onTap: () {
                _hold(0);
                setState(() => level.value = 0);
                ctl.ready = false;
                ctl.hint = null;
              }),
        ]);
    // On a phone held sideways the vessels need all the height.
    return LayoutBuilder(builder: (_, b) => b.maxHeight < 330 && b.maxWidth > 500 ? Row(children: [scene, SizedBox(width: 190, child: buttons)]) : Column(children: [scene, const SizedBox(height: 8), buttons]));
  }
}

class _PourPainter extends CustomPainter {
  _PourPainter(this.tilt, this.level, this.line, this.plant);
  final double tilt, level, line;
  final bool plant;
  @override
  void paint(Canvas c, Size z) {
    final s = math.min(z.width / 1.0, z.height / 1.16), o = Offset(z.width / 2 - s * .73, z.height / 2 - s * .4);
    c.translate(o.dx, o.dy);
    final glass = Paint()..color = const Color(0x55B7D0D8), edge = Paint()..color = const Color(0xFF8FB0BA)..style = PaintingStyle.stroke..strokeWidth = s * .012..strokeJoin = StrokeJoin.round, water = Paint()..color = const Color(0xFF8CC0DA);
    // Receiving vessel.
    final v = Rect.fromLTWH(s * .82, s * .48, s * .36, s * .44), full = v.height * .92;
    if (plant) {
      final pot = Path()..addPolygon([v.topLeft, v.topRight, v.bottomRight - Offset(v.width * .16, 0), v.bottomLeft + Offset(v.width * .16, 0)], true);
      c.drawPath(pot, Paint()..color = const Color(0xFFC07A58));
      c.save();
      c.clipPath(pot);
      c.drawRect(Rect.fromLTWH(v.left, v.top + v.height * .06, v.width, v.height), Paint()..color = const Color(0xFFA08061));
      c.drawRect(Rect.fromLTWH(v.left, v.bottom - full * level, v.width, full * level), Paint()..color = const Color(0xFF5B4331));
      c.restore();
      c.drawPath(pot, Paint()..color = const Color(0xFF9C5D40)..style = PaintingStyle.stroke..strokeWidth = s * .014);
      final lift = math.min(1.0, level / line), g = Paint()..color = const Color(0xFF6F9E4B)..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = s * .014, base = Offset(v.center.dx, v.top + v.height * .06);
      for (final m in const [-1, 1]) {
        // Leaves lift as the soil is watered.
        final tip = base + Offset(m * s * .17, -s * (.06 + .16 * lift));
        c.drawLine(base, base - Offset(0, s * .24), g);
        c.drawPath(Path()..moveTo(base.dx, base.dy - s * .1)..quadraticBezierTo(base.dx + m * s * .1, tip.dy - s * .1, tip.dx, tip.dy)..quadraticBezierTo(base.dx + m * s * .1, tip.dy + s * .07, base.dx, base.dy - s * .1), Paint()..color = const Color(0xFF7DAF4C));
      }
    } else {
      final cup = RRect.fromRectAndCorners(v, bottomLeft: Radius.circular(s * .05), bottomRight: Radius.circular(s * .05));
      c.drawRRect(cup, glass);
      c.save();
      c.clipRRect(cup);
      c.drawRect(Rect.fromLTWH(v.left, v.bottom - full * level, v.width, full * level), water);
      c.restore();
      c.drawRRect(cup, edge);
    }
    final y = v.bottom - full * line, near = (level - line).abs() < .07;
    for (final x in [v.left - s * .05, v.right]) {
      c.drawLine(Offset(x, y), Offset(x + s * .05, y), Paint()..color = near ? LrColors.forest : const Color(0xFFB5694B)..strokeWidth = s * .018..strokeCap = StrokeCap.round);
    }
    // Pouring vessel, turning about its lip.
    final lip = Offset(s * .8, s * .2), a = tilt * 1.25;
    if (tilt > .35 && level < 1) {
      final w = s * .035 * ((tilt - .35) * 1.6 + .3), end = plant ? v.top + v.height * .06 : v.bottom - full * level;
      c.drawPath(Path()..moveTo(lip.dx - w / 2, lip.dy)..quadraticBezierTo(lip.dx + s * .06, lip.dy + s * .02, lip.dx + s * .09 - w / 2, end)..lineTo(lip.dx + s * .09 + w / 2, end)..quadraticBezierTo(lip.dx + s * .06 + w, lip.dy, lip.dx + w / 2, lip.dy - w * .3)..close(), water);
    }
    c.save();
    c.translate(lip.dx, lip.dy);
    c.rotate(a);
    final j = Path()
      ..moveTo(0, 0)
      ..lineTo(-s * .06, s * .06)
      ..quadraticBezierTo(-s * .02, s * .28, -s * .08, s * .38)
      ..lineTo(-s * .38, s * .38)
      ..quadraticBezierTo(-s * .44, s * .28, -s * .38, s * .02)
      ..close();
    c.drawPath(j, Paint()..color = plant ? const Color(0xFF9DBBAE) : const Color(0x55B7D0D8));
    c.save();
    c.clipPath(j);
    c.rotate(-a); // the surface stays level whatever the jug does
    final top = lerp(s * .1, s * .02, level) - 0;
    if (!plant) c.drawRect(Rect.fromLTWH(-s, top + (1 - tilt) * s * .02, s * 2, s), water);
    c.restore();
    c.drawPath(j, plant ? (Paint()..color = const Color(0xFF6E9080)..style = PaintingStyle.stroke..strokeWidth = s * .012) : edge);
    c.drawPath(Path()..moveTo(-s * .39, s * .08)..cubicTo(-s * .56, s * .06, -s * .56, s * .3, -s * .41, s * .28), Paint()..color = plant ? const Color(0xFF6E9080) : const Color(0xFF8FB0BA)..style = PaintingStyle.stroke..strokeWidth = s * .028..strokeCap = StrokeCap.round);
    c.restore();
  }

  @override
  bool shouldRepaint(_PourPainter o) => o.tilt != tilt || o.level != level;
}

/// Rub, wipe or sweep until the surface is clear.
class ScrubActivity extends ActivityBody {
  const ScrubActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<ScrubActivity> createState() => _ScrubState();
}

class _ScrubState extends ActivityBodyState<ScrubActivity> {
  static const n = 14;
  String get kind => cfg['kind'] as String;
  late List<double> dirt = _fresh();
  Offset? _tool;
  late final _leaves = () {
    final r = math.Random(4);
    return [for (var i = 0; i < 16; i++) (Offset(.08 + r.nextDouble() * .6, .1 + r.nextDouble() * .8), r.nextDouble() * tau)];
  }();
  late List<Offset> leaves = [for (final l in _leaves) l.$1];

  List<double> _fresh() {
    final r = math.Random(8);
    return [for (var i = 0; i < n * n; i++) kind == 'fruit' && dist(Offset((i % n + .5) / n, (i ~/ n + .5) / n), const Offset(.5, .55)) > .36 ? 0 : r.nextDouble() < .62 ? .5 + r.nextDouble() * .5 : 0];
  }

  void _rub(Offset p, Offset d) {
    setState(() {
      _tool = p;
      if (kind == 'floor') {
        for (var i = 0; i < leaves.length; i++) {
          if (dist(leaves[i], p) < .13 && leaves[i].dx < .84) leaves[i] = Offset((leaves[i].dx + d.dx * 1.1).clamp(.03, .97), (leaves[i].dy + d.dy * 1.1).clamp(.04, .96));
        }
        ctl.ready = leaves.every((l) => l.dx > .8);
      } else {
        for (var i = 0; i < n * n; i++) {
          if (dirt[i] > 0 && dist(Offset((i % n + .5) / n, (i ~/ n + .5) / n), p) < .11) dirt[i] = math.max(0, dirt[i] - .22);
        }
        ctl.ready = dirt.every((x) => x < .05);
      }
    });
    ctl.touched();
  }

  /// One step for switch, keyboard and screen-reader users.
  void _step() {
    if (kind == 'floor') {
      final i = leaves.indexWhere((l) => l.dx <= .8);
      if (i < 0) return;
      setState(() => leaves[i] = Offset(.84 + (i % 3) * .05, .1 + i / 20));
      ctl.ready = leaves.every((l) => l.dx > .8);
    } else {
      final i = dirt.indexWhere((x) => x > 0);
      if (i < 0) return;
      final row = i ~/ (n * 2);
      setState(() {
        for (var k = 0; k < n * n; k++) {
          if (k ~/ (n * 2) == row) dirt[k] = 0;
        }
      });
      ctl.ready = dirt.every((x) => x < .05);
    }
    sound('paper', gain: .6);
    ctl.touched();
  }

  @override
  Future<void> demo() async {
    final sd = [...dirt], sl = [...leaves];
    dirt = _fresh();
    leaves = [for (final l in _leaves) l.$1];
    for (var k = 0; k < 2; k++) {
      for (var i = 0; i <= 24; i++) {
        if (!mounted) return;
        _rub(Offset(.1 + i / 24 * .76, .3 + k * .2), const Offset(.76 / 24, 0));
        await Future<void>.delayed(const Duration(milliseconds: 45));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      dirt = sd;
      leaves = sl;
      _tool = null;
    });
    ctl.ready = false;
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final z = kind == 'fruit' ? Size.square(b.biggest.shortestSide) : b.biggest;
            Offset u(Offset p) => Offset(p.dx / z.width, p.dy / z.height);
            return Center(
              child: SizedBox.fromSize(
                size: z,
                child: Semantics(
                  label: '${dirt.where((x) => x > 0).length}',
                  child: GestureDetector(
                    onPanStart: (d) {
                      sound('paper', gain: .5);
                      _rub(u(d.localPosition), Offset.zero);
                    },
                    onPanUpdate: (d) => _rub(u(d.localPosition), u(d.delta)),
                    onPanEnd: (_) => setState(() => _tool = null),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(
                          child: kind == 'fruit'
                              ? const FaceView(Face('o:apple'))
                              : DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(colors: kind == 'floor' ? const [Color(0xFFE6D8C0), Color(0xFFEFE4D0)] : const [Color(0xFFC79C70), Color(0xFFDDB88E)]), border: Border.all(color: LrColors.woodDark, width: kind == 'floor' ? 0 : 5)))),
                      if (kind == 'floor')
                        Positioned(right: 0, top: 0, bottom: 0, width: z.width * .2, child: const DecoratedBox(decoration: BoxDecoration(color: Color(0x33526D50), borderRadius: BorderRadius.horizontal(right: Radius.circular(18))))),
                      if (kind != 'floor') Positioned.fill(child: CustomPaint(painter: _DirtPainter([...dirt], n, kind == 'fruit' ? const Color(0xFF6B4A2C) : const Color(0xFFF3E7CF)))),
                      if (kind == 'floor')
                        for (var i = 0; i < leaves.length; i++)
                          Positioned(left: leaves[i].dx * z.width - 20, top: leaves[i].dy * z.height - 20, width: 40, height: 40, child: Transform.rotate(angle: _leaves[i].$2, child: const FaceView(Face('o:mapleleaf')))),
                      if (_tool != null) Positioned(left: _tool!.dx * z.width - 40, top: _tool!.dy * z.height - 50, width: 80, height: 80, child: IgnorePointer(child: FaceView(Face(kind == 'floor' ? 'o:broom' : 'o:sponge')))),
                    ]),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        KidButton(label: ref.read(contentProvider).names[kind == 'floor' ? 'broom' : 'sponge']!(lang), picture: FaceView(Face(kind == 'floor' ? 'o:broom' : 'o:sponge')), onTap: _step),
      ]);
}

class _DirtPainter extends CustomPainter {
  _DirtPainter(this.d, this.n, this.col);
  final List<double> d;
  final int n;
  final Color col;
  @override
  void paint(Canvas c, Size s) {
    final r = math.Random(2);
    for (var i = 0; i < d.length; i++) {
      final a = r.nextDouble(), b = r.nextDouble();
      if (d[i] <= 0) continue;
      c.drawCircle(Offset((i % n + .2 + a * .6) / n * s.width, (i ~/ n + .2 + b * .6) / n * s.height), s.shortestSide / n * (.2 + .35 * a), Paint()..color = col.withValues(alpha: d[i] * .8));
    }
  }

  @override
  bool shouldRepaint(_DirtPainter o) => true;
}

/// Dressing frames: a zip that joins two sides, and buttons that pass through their holes.
class FrameActivity extends ActivityBody {
  const FrameActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<FrameActivity> createState() => _FrameState();
}

class _FrameState extends ActivityBodyState<FrameActivity> {
  static const count = 5;
  bool get zip => cfg['kind'] == 'zipper';
  bool get closing => cfg['close'] == true;
  late double z = 0;
  late List<double> b = List.filled(count, closing ? 0 : 1);
  bool _wasUp = false;

  void _zip(double v) {
    setState(() => z = v.clamp(0, 1));
    if (z > .97) _wasUp = true;
    ctl.touched();
    ctl.ready = _wasUp && z < .04;
  }

  void _button(int i, double v, {bool end = false}) {
    setState(() => b[i] = end ? (v > .5 ? 1 : 0) : v.clamp(0, 1));
    if (end) {
      sound('place', gain: .5);
      ctl.touched();
      ctl.ready = b.every((x) => x == (closing ? 1 : 0));
    }
  }

  @override
  Future<void> demo() async {
    final sz = z, sb = [...b];
    for (var i = 0; i <= 40; i++) {
      if (!mounted) return;
      setState(() => zip ? z = i / 40 : b[0] = closing ? i / 40 : 1 - i / 40);
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      z = sz;
      b = sb;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final s = box.biggest, w = math.min(s.width, s.height * .8), h = math.min(s.height, w * 1.25), x0 = (s.width - w) / 2, y0 = (s.height - h) / 2;
        double y(int i) => y0 + h * (.14 + i * .18);
        return Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _FramePainter(Rect.fromLTWH(x0, y0, w, h), zip, z, b))),
          if (zip)
            Positioned(
              left: s.width / 2 - 44,
              top: y0 + h * (.88 - .76 * z) - 44,
              width: 88,
              height: 88,
              child: GestureDetector(
                onVerticalDragUpdate: (d) => _zip(z - d.delta.dy / (h * .76)),
                child: FocusTap(label: '${(z * 100).round()} %', radius: 44, onTap: () => _zip(z < .5 ? (z + .25 > .7 ? 1 : z + .25) : z == 1 ? .74 : z - .25 < .3 ? 0 : z - .25), child: const SizedBox.expand()),
              ),
            )
          else
            for (var i = 0; i < count; i++)
              Positioned(
                left: x0 + w * (.34 + .16 * b[i]) - 36,
                top: y(i) - 32,
                width: 72,
                height: 64,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) => _button(i, b[i] + d.delta.dx / (w * .16)),
                  onHorizontalDragEnd: (_) => _button(i, b[i], end: true),
                  child: FocusTap(label: '${ref.read(contentProvider).names['button']!(lang)} ${i + 1}', onTap: () => _button(i, 1 - b[i].roundToDouble(), end: true), child: Center(child: SizedBox.square(dimension: math.min(46, w * .13), child: const FaceView(Face('o:button'))))),
                ),
              ),
        ]);
      });
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.r, this.zip, this.z, this.b);
  final Rect r;
  final bool zip;
  final double z;
  final List<double> b;
  @override
  void paint(Canvas c, Size s) {
    final w = r.width, h = r.height, wood = Paint()..color = LrColors.wood, inner = r.deflate(w * .06);
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(w * .04)), wood);
    c.drawRect(inner, Paint()..color = const Color(0xFFF2EADB));
    final cloth = Paint()..color = zip ? const Color(0xFF6F8FA3) : const Color(0xFFD9A79A), under = Paint()..color = zip ? const Color(0xFF7D9CB0) : const Color(0xFFE6BEB2);
    final mid = r.center.dx;
    if (zip) {
      final y = r.top + h * (.88 - .76 * z), gap = w * .14 * (1 - z * .4);
      for (final m in const [-1, 1]) {
        c.drawPath(
            Path()
              ..moveTo(m < 0 ? inner.left : inner.right, inner.top)
              ..lineTo(mid + m * gap, inner.top)
              ..quadraticBezierTo(mid + m * gap * .5, (inner.top + y) / 2, mid, y)
              ..lineTo(mid, inner.bottom)
              ..lineTo(m < 0 ? inner.left : inner.right, inner.bottom)
              ..close(),
            m < 0 ? cloth : under);
      }
      final metal = Paint()..color = const Color(0xFFD9C38A)..strokeWidth = w * .012..strokeCap = StrokeCap.round;
      for (var i = 0; i < 34; i++) {
        final t = i / 33, ty = inner.top + (inner.bottom - inner.top) * t;
        final open = ty < y ? gap * math.pow(1 - (ty - inner.top) / (y - inner.top), 1.6) : 0.0;
        c.drawLine(Offset(mid - open - w * .02, ty), Offset(mid - open + w * .008, ty), metal);
        c.drawLine(Offset(mid + open - w * .008, ty + h * .008), Offset(mid + open + w * .02, ty + h * .008), metal);
      }
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(mid, y), width: w * .1, height: w * .1), Radius.circular(w * .025)), Paint()..color = const Color(0xFFB9973F));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(mid, y + w * .1), width: w * .06, height: w * .13), Radius.circular(w * .03)), Paint()..color = const Color(0xFFD9C38A));
    } else {
      c.drawRect(Rect.fromLTRB(inner.left, inner.top, mid + w * .02, inner.bottom), under);
      c.drawRect(Rect.fromLTRB(mid - w * .06, inner.top, inner.right, inner.bottom), cloth);
      c.drawLine(Offset(mid - w * .06, inner.top), Offset(mid - w * .06, inner.bottom), Paint()..color = const Color(0xFFB98275)..strokeWidth = 2);
      for (var i = 0; i < b.length; i++) {
        final o = Offset(r.left + w * .5, r.top + h * (.14 + i * .18));
        c.drawLine(o - Offset(w * .05, 0), o + Offset(w * .05, 0), Paint()..color = const Color(0xFF8E5B4F)..strokeWidth = w * .016..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) => true;
}
