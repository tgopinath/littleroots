import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import 'common.dart';

/// Digital version of sandpaper letters and numerals: the path is followed in writing direction. Leaving it simply stops the sand.
class TraceActivity extends ActivityBody {
  const TraceActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<TraceActivity> createState() => _TraceState();
}

class _TraceState extends ActivityBodyState<TraceActivity> {
  late final glyphs = (cfg['glyphs'] as List).cast<String>();
  int g = 0, stroke = 0;
  double done = 0; // points reached on the current stroke
  bool _on = false, _demo = false;
  List<List<Offset>> get strokes => ref.read(contentProvider).strokes[glyphs[g]]!;
  bool get finished => stroke >= strokes.length;

  void _open(int i) => setState(() {
        g = i;
        stroke = 0;
        done = 0;
      });

  void _advance() {
    if (done < strokes[stroke].length - 1.5) return;
    stroke++;
    done = 0;
    _on = false;
    if (finished && !_demo) {
      sound('place', gain: .5);
      ctl.touched();
      ctl.ready = true;
      if (RegExp(r'\d').hasMatch(glyphs[g])) say(glyphs[g]);
    }
  }

  void _follow(Offset p) {
    if (finished || _demo || !_on) return;
    final s = strokes[stroke];
    // Look only a little way ahead, so the stroke cannot be skipped or drawn backwards.
    for (var i = done.floor(); i < math.min(s.length, done.floor() + 7); i++) {
      if (dist(s[i], p) < 11 && i > done) done = i.toDouble();
    }
    setState(_advance);
  }

  @override
  Future<void> demo() async {
    if (_demo) return;
    final (st, dn) = (stroke, done);
    setState(() {
      _demo = true;
      stroke = 0;
      done = 0;
    });
    while (mounted && !finished) {
      setState(() {
        done += .5;
        _advance();
      });
      await Future<void>.delayed(const Duration(milliseconds: 28));
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) {
      setState(() {
        _demo = false;
        stroke = st;
        done = dn;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final s = b.biggest.shortestSide;
            Offset u(Offset p) => p / s * 100;
            return Center(
              child: Semantics(
                label: glyphs[g],
                child: SizedBox.square(
                  dimension: s,
                  child: GestureDetector(
                    onPanDown: (d) {
                      if (finished) return _open(g);
                      final p = u(d.localPosition), s = strokes[stroke];
                      _on = dist(p, s[done.floor()]) < 15;
                      if (_on) _follow(p);
                      if (s.length <= 2 && _on) {
                        setState(() {
                          done = s.length.toDouble();
                          _advance();
                        });
                      }
                    },
                    onPanUpdate: (d) => _follow(u(d.localPosition)),
                    child: CustomPaint(painter: _TracePainter(strokes, stroke, done)),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: glyphs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => KidButton(label: glyphs[i], selected: i == g, onTap: () => _open(i)),
          ),
        ),
      ]);
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.s, this.stroke, this.done);
  final List<List<Offset>> s;
  final int stroke;
  final double done;
  @override
  void paint(Canvas c, Size z) {
    final k = z.width / 100;
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & z, const Radius.circular(20)), Paint()..color = const Color(0xFFDCE4D2));
    Paint p(Color col, double w) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(List<Offset> l, Paint q) {
      if (l.isEmpty) return;
      final path = Path()..moveTo(l.first.dx * k, l.first.dy * k);
      for (final o in l.skip(1)) {
        path.lineTo(o.dx * k, o.dy * k);
      }
      if (l.length == 1) path.lineTo(l.first.dx * k + .1, l.first.dy * k);
      c.drawPath(path, q);
    }

    for (final l in s) {
      line(l, p(const Color(0xFFF7F1E2), 11));
    }
    for (var i = 0; i < s.length; i++) {
      if (i < stroke) line(s[i], p(const Color(0xFFC49A5E), 9));
    }
    if (stroke < s.length) {
      final l = s[stroke], n = done.floor().clamp(0, l.length - 1);
      if (done > 0) line(l.sublist(0, n + 1), p(const Color(0xFFC49A5E), 9));
      final a = l[n], b = l[math.min(n + 4, l.length - 1)];
      c.drawCircle(a * k, 4.4 * k, Paint()..color = LrColors.forest);
      if (dist(a, b) > 1) {
        final d = (b - a).direction;
        final t = a + Offset.fromDirection(d, 9);
        c.drawPath(Path()..addPolygon([for (final (r, q) in const [(3.2, 0.0), (2.6, 2.4), (2.6, -2.4)]) (t + Offset.fromDirection(d + q, r)) * k], true), Paint()..color = LrColors.forest);
      }
    }
  }

  @override
  bool shouldRepaint(_TracePainter o) => o.stroke != stroke || o.done != done || o.s != s;
}
