import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/lang/words.dart' show Words;
import '../../core/theme/tokens.dart';
import '../activity_engine/content.dart';

/// A face is what a piece or place looks like, written as "kind:arguments" in content. The full list is in docs/14_CONTENT_AUTHORING.md.
/// Anything that carries a measurement (rods, cubes, fractions, beads) is drawn from exact ratios, never from a picture.
class Face {
  const Face(this.spec, {this.label, this.say, this.big, this.lang, this.nameId});
  factory Face.of(Object o) => o is String
      ? Face(o)
      : Face((o as Map)['face'] as String, label: _t(o['label']), say: o['say'] as String?, big: o['big'] as String?, lang: o['lang'] as String?, nameId: o['name'] as String?);
  static Map<String, String>? _t(Object? o) => o == null ? null : o is String ? {'en': o} : (o as Map).map((k, v) => MapEntry('$k', '$v'));

  final String spec;
  final Map<String, String>? label;
  final String? say, big, lang, nameId;

  List<String> get parts => spec.split(':');
  String get kind => parts[0];

  /// Two pieces with the same key are interchangeable.
  String get key => '$spec|${label?['en'] ?? ''}';

  String name(Content c, String lang) {
    if (label != null) return label![lang] ?? Words.of(lang, label!['en']!);
    final p = parts;
    String n(String id) => c.names[id]?.call(lang) ?? id.replaceAll('_', ' ');
    if (nameId != null) return n(nameId!);
    return switch (p[0]) {
      'o' || 'h' || 'c' || 's' || 'm' || 'plant' => n(p[1]),
      'z' => n(p[2]),
      't' => spec.substring(2),
      'f' || 'd' || 'nq' || 'rod' => p[1],
      'q' => '${p[1]} ${n(p[2])}',
      'coin' => '₹${p[1]}',
      'r' => p[1],
      'a' => switch (lang) { 'ta' => 'ஒலி', 'hi' => 'आवाज़', _ => Words.of(lang, 'sound') },
      'cyl' || 'bk' => switch (lang) { 'ta' => 'அளவு ${p[1]}', 'hi' => 'आकार ${p[1]}', _ => Words.of(lang, 'size ${p[1]}') },
      _ => p.length > 1 ? p[1] : p[0],
    };
  }

  String spoken(Content c, String l) => say ?? name(c, l);
  String? get sound => kind == 'a' ? parts[1] : null;
}

Color hex(String h) => Color(int.parse('FF$h', radix: 16));

class FaceView extends StatelessWidget {
  const FaceView(this.face, {super.key, this.content, this.outline = false});
  final Face face;
  final Content? content;

  /// The empty place for this face: a shadow, a socket or an outline.
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final p = face.parts;
    Widget img(String n, {double scale = 1}) => LayoutBuilder(builder: (context, b) {
          final px = (math.min(b.maxWidth, b.maxHeight) * MediaQuery.devicePixelRatioOf(context)).clamp(32, 384).round();
          return FractionallySizedBox(widthFactor: scale, heightFactor: scale, child: Image.asset('assets/objects/$n.webp', cacheWidth: px, fit: BoxFit.contain, excludeFromSemantics: true, gaplessPlayback: true));
        });
    Widget shadow(Widget w) => ColorFiltered(colorFilter: ColorFilter.mode(LrColors.woodDark.withValues(alpha: .55), BlendMode.srcIn), child: w);
    Widget text(String s, {Color? color}) => FittedBox(
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(s, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 44, height: 1.3, fontWeight: FontWeight.w400, color: color ?? LrColors.ink))));
    Widget out = switch (p[0]) {
      'o' => outline ? shadow(img(p[1])) : img(p[1]),
      'h' => shadow(img(p[1])),
      'z' => img(p[2], scale: double.parse(p[1])),
      't' => text(face.spec.substring(2)),
      'f' => text(p[1]),
      'q' when p[2] != 'bead' => _Quantity(int.parse(p[1]), (_) => img(p[2])),
      'nq' => Column(children: [Expanded(flex: 3, child: text(p[1])), Expanded(flex: 2, child: _Quantity(int.parse(p[1]), (_) => const CustomPaint(painter: FacePainter(['q', '1', 'bead']), size: Size.infinite)))]),
      _ => CustomPaint(painter: FacePainter(p, outline: outline, content: content), size: Size.infinite),
    };
    if (face.big != null) out = Column(children: [Expanded(flex: 3, child: text(face.big!)), Expanded(flex: 2, child: out)]);
    return Center(child: AspectRatio(aspectRatio: p[0] == 't' && face.big == null ? 1.6 : 1, child: out));
  }
}

class _Quantity extends StatelessWidget {
  const _Quantity(this.n, this.item);
  final int n;
  final Widget Function(int) item;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final g = gridIn(Offset.zero & Size(b.maxWidth, b.maxHeight), n, 1);
        return Stack(children: [for (var i = 0; i < n; i++) Positioned.fromRect(rect: g[i].deflate(g[i].width * .05), child: item(i))]);
      });
}

/// Largest equal cells of [aspect] (width / height) that hold [n] items inside [r], centred, last row centred too.
List<Rect> gridIn(Rect r, int n, double aspect, {double max = double.infinity}) {
  if (n <= 0 || r.width <= 0 || r.height <= 0) return [for (var i = 0; i < n; i++) Rect.fromCenter(center: r.center, width: 0, height: 0)];
  var best = 0.0, cols = 1;
  for (var c = 1; c <= n; c++) {
    final rows = (n / c).ceil(), w = math.min(r.width / c, r.height / rows * aspect);
    if (w > best + .01) (best, cols) = (w, c);
  }
  best = math.min(best, max);
  final h = best / aspect, rows = (n / cols).ceil();
  final gx = math.min((r.width - best * cols) / cols, best * .35), gy = math.min((r.height - h * rows) / rows, h * .3);
  return [
    for (var i = 0; i < n; i++)
      () {
        final row = i ~/ cols, inRow = row == rows - 1 ? n - row * cols : cols;
        final x = r.center.dx + (i % cols - (inRow - 1) / 2) * (best + gx), y = r.center.dy + (row - (rows - 1) / 2) * (h + gy);
        return Rect.fromCenter(center: Offset(x, y), width: best, height: h);
      }()
  ];
}

Path shapePath(String s, Rect r) {
  final c = r.center, k = r.shortestSide / 2;
  Path poly(int n, [double turn = -math.pi / 2]) => Path()..addPolygon([for (var i = 0; i < n; i++) c + Offset.fromDirection(turn + 2 * math.pi * i / n, k)], true);
  return switch (s) {
    'circle' => Path()..addOval(Rect.fromCircle(center: c, radius: k)),
    'square' => Path()..addRect(Rect.fromCenter(center: c, width: k * 1.7, height: k * 1.7)),
    'rectangle' => Path()..addRect(Rect.fromCenter(center: c, width: k * 2, height: k * 1.2)),
    'oval' => Path()..addOval(Rect.fromCenter(center: c, width: k * 2, height: k * 1.3)),
    'rhombus' => Path()..addPolygon([c + Offset(0, -k), c + Offset(k * .65, 0), c + Offset(0, k), c + Offset(-k * .65, 0)], true),
    'triangle' => poly(3).shift(Offset(0, k * .2)),
    'pentagon' => poly(5),
    _ => poly(6, 0),
  };
}

class FacePainter extends CustomPainter {
  const FacePainter(this.p, {this.outline = false, this.content});
  final List<String> p;
  final bool outline;
  final Content? content;

  @override
  bool shouldRepaint(FacePainter o) => o.p.join() != p.join() || o.outline != outline;
  @override
  SemanticsBuilderCallback? get semanticsBuilder => null;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size, sq = Rect.fromCircle(center: r.center, radius: r.shortestSide / 2);
    final s = sq.width;
    final socket = Paint()..color = const Color(0xFF8A6746).withValues(alpha: .55);
    switch (p[0]) {
      case 's':
        final path = shapePath(p[1], sq.deflate(s * .1));
        if (outline) {
          canvas.drawPath(path, socket);
        } else {
          _solid(canvas, path, p.length > 2 ? hex(p[2]) : const Color(0xFF2B5EA6));
        }
      case 'c':
        final b = RRect.fromRectAndRadius(sq.deflate(s * .06), Radius.circular(s * .08));
        canvas.drawRRect(b, Paint()..color = const Color(0xFFF7F1E4)); // the tablet's wooden ends
        canvas.drawRRect(b, _line(LrColors.woodDark, s * .012));
        canvas.drawRect(Rect.fromCenter(center: sq.center, width: s * .88, height: s * .62), Paint()..color = hex(p[2]));
      case 'd':
        final n = int.parse(p[1]);
        for (var i = 0; i < n; i++) {
          // Pairs side by side; an odd one stands alone in the middle.
          final row = i ~/ 2, rows = (n + 1) ~/ 2, alone = n.isOdd && i == n - 1;
          canvas.drawCircle(Offset(sq.center.dx + (alone ? 0 : (i.isEven ? -.16 : .16) * s), sq.center.dy + (row - (rows - 1) / 2) * s * .2), s * .08, Paint()..color = MaterialColors.counter);
        }
      case 'q' || 'counter':
        for (final c in gridIn(sq, p.length > 1 ? int.parse(p[1]) : 1, 1)) {
          p[0] == 'counter' ? _bead(canvas, c.center, c.width * .42, MaterialColors.counter, flat: true) : _bead(canvas, c.center, c.width * .44, MaterialColors.golden);
        }
      case 'k':
        _sock(canvas, sq);
      case 'p':
        final b = RRect.fromRectAndRadius(sq.deflate(s * .05), Radius.circular(s * .1));
        canvas.save();
        canvas.clipRRect(b);
        _pattern(canvas, sq, p[1], hex(p[2]));
        canvas.restore();
      case 'b':
        _golden(canvas, sq, p[1]);
      case 'bk':
        final n = int.parse(p[1]), h = s * (.38 + .1 * n), w = s * .34;
        final b = Rect.fromLTWH(sq.center.dx - w / 2, sq.bottom - h, w, h);
        const cols = [Color(0xFFB5695A), Color(0xFF6F8C9E), Color(0xFFC9A24B), Color(0xFF7F9166), Color(0xFF9A7FA6), Color(0xFFA9795A)];
        _solid(canvas, Path()..addRRect(RRect.fromRectAndRadius(b, Radius.circular(s * .03))), cols[n % 6]);
        for (final y in [.12, .18, .86]) {
          canvas.drawLine(b.topLeft + Offset(w * .08, h * y), b.topLeft + Offset(w * .92, h * y), _line(const Color(0xCCF6E9C8), s * .014));
        }
      case 'cyl':
        // Real blocks run from 1 cm to 5.5 cm across at equal height.
        final n = int.parse(p[1]), d = s * (.2 + .1 * n), c = sq.center + Offset(0, s * .1);
        final top = Rect.fromCenter(center: c - Offset(0, outline ? 0 : s * .22), width: d, height: d * .36);
        if (outline) {
          canvas.drawOval(top, Paint()..color = const Color(0xFF6B4C30));
          canvas.drawArc(top.shift(Offset(0, s * .02)), 0, math.pi, false, _line(const Color(0x66FFFFFF), s * .012));
        } else {
          final body = Path()
            ..addRect(Rect.fromLTRB(top.left, top.center.dy, top.right, top.center.dy + s * .46))
            ..addOval(top.shift(Offset(0, s * .46)));
          canvas.drawPath(body, Paint()..shader = const LinearGradient(colors: [Color(0xFFB98A5C), Color(0xFFE3C296), Color(0xFFAF8054)]).createShader(top));
          canvas.drawOval(top, Paint()..color = const Color(0xFFE9CDA4));
          canvas.drawRect(Rect.fromCenter(center: top.center - Offset(0, s * .06), width: s * .025, height: s * .12), Paint()..color = const Color(0xFF6B4C30));
          canvas.drawCircle(top.center - Offset(0, s * .13), s * .045, Paint()..color = const Color(0xFF8A6240));
        }
      case 'bar':
        final h = s * .92 * double.parse(p[1]), w = s * double.parse(p[2]);
        _solid(canvas, Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(sq.center.dx - w / 2, sq.bottom - s * .04 - h, w, h), Radius.circular(s * .02))), const Color(0xFFB98A5C));
      case 'rod':
        final n = int.parse(p[1]), u = s / 10.5, y = sq.center.dy - u * .6;
        for (var i = 0; i < n; i++) {
          canvas.drawRect(Rect.fromLTWH(sq.left + u * .25 + i * u, y, u, u * 1.2), Paint()..color = i.isEven ? MaterialColors.redRod : MaterialColors.blueRod);
        }
      case 'a':
        _solid(canvas, Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: sq.center, width: s * .56, height: s * .8), Radius.circular(s * .12))), const Color(0xFFC9A27A));
        _waves(canvas, sq, 1, LrColors.ink);
      case 'wave':
        _waves(canvas, sq, double.parse(p[1]), LrColors.ink);
      case 'note':
        final up = p[1] == '1', y = sq.top + s * (up ? .3 : .74);
        for (var i = 0; i < 5; i++) {
          canvas.drawLine(Offset(sq.left + s * .1, sq.top + s * (.3 + i * .11)), Offset(sq.right - s * .1, sq.top + s * (.3 + i * .11)), _line(LrColors.inkSoft, s * .01));
        }
        canvas.drawOval(Rect.fromCenter(center: Offset(sq.center.dx, y), width: s * .18, height: s * .13), Paint()..color = LrColors.ink);
        canvas.drawLine(Offset(sq.center.dx + (up ? -.085 : .085) * s, y), Offset(sq.center.dx + (up ? -.085 : .085) * s, y + (up ? .34 : -.34) * s), _line(LrColors.ink, s * .02));
      case 'r':
        final f = p[1].split('/').map(int.parse).toList(), c = sq.center, k = s * .44;
        canvas.drawCircle(c, k, Paint()..color = const Color(0xFFF3ECDD));
        for (var i = 0; i < f[0]; i++) {
          canvas.drawArc(Rect.fromCircle(center: c, radius: k), -math.pi / 2 + 2 * math.pi * i / f[1], 2 * math.pi / f[1], true, Paint()..color = MaterialColors.redRod);
        }
        for (var i = 0; i < f[1]; i++) {
          canvas.drawLine(c, c + Offset.fromDirection(-math.pi / 2 + 2 * math.pi * i / f[1], k), _line(Colors.white, s * .015));
        }
        canvas.drawCircle(c, k, _line(LrColors.woodDark, s * .015));
      case 'coin':
        final v = int.parse(p[1]), k = s * (v <= 2 ? .36 : v == 5 ? .39 : .44);
        final gold = v >= 5;
        _bead(canvas, sq.center, k, gold ? const Color(0xFFD0A74E) : const Color(0xFFBFC3C6), flat: true);
        canvas.drawCircle(sq.center, k * .84, _line(const Color(0x55000000), s * .012));
        _label(canvas, sq.center, '₹$v', k * .95);
      case 'm':
        _continent(canvas, sq);
      case 'plant':
        _plant(canvas, sq, p[1]);
      case 'eggs':
        final l = Path()
          ..moveTo(sq.left + s * .06, sq.center.dy + s * .2)
          ..quadraticBezierTo(sq.center.dx - s * .1, sq.top - s * .06, sq.right - s * .05, sq.top + s * .24)
          ..quadraticBezierTo(sq.center.dx + s * .25, sq.bottom + s * .02, sq.left + s * .06, sq.center.dy + s * .2);
        _solid(canvas, l, const Color(0xFF7FA95C));
        canvas.drawLine(Offset(sq.left + s * .08, sq.center.dy + s * .19), Offset(sq.right - s * .1, sq.top + s * .26), _line(const Color(0xFF5E8641), s * .015));
        for (final o in const [Offset(-.12, 0), Offset(.02, -.06), Offset(.0, .09), Offset(.16, .02), Offset(.15, -.13)]) {
          _bead(canvas, sq.center + o * s, s * .045, const Color(0xFFF6F0D8));
        }
      case 'spindle':
        final path = Path()
          ..moveTo(sq.center.dx, sq.top + s * .04)
          ..quadraticBezierTo(sq.center.dx + s * .17, sq.center.dy, sq.center.dx, sq.bottom - s * .04)
          ..quadraticBezierTo(sq.center.dx - s * .17, sq.center.dy, sq.center.dx, sq.top + s * .04);
        _solid(canvas, path, const Color(0xFFD2A877));
      case 'xylo':
        for (var i = 0; i < 5; i++) {
          final h = s * (.86 - i * .12);
          _solid(canvas, Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(sq.left + s * (.16 + i * .17), sq.center.dy), width: s * .13, height: h), Radius.circular(s * .03))), const [Color(0xFFB9574A), Color(0xFFD98B4B), Color(0xFFDDB94F), Color(0xFF7FA365), Color(0xFF6A94AE)][i]);
        }
      case 'hollow':
        canvas.drawOval(Rect.fromCenter(center: sq.center, width: s * .8, height: s * .74), Paint()..shader = const RadialGradient(colors: [Color(0xFF8E6A48), Color(0xFFB48B63)]).createShader(sq));
    }
  }

  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w;

  void _solid(Canvas c, Path path, Color col) {
    final b = path.getBounds();
    c.drawPath(path.shift(Offset(0, b.shortestSide * .035)), Paint()..color = const Color(0x2A3A2A18));
    c.drawPath(path, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(col, Colors.white, .14)!, col, Color.lerp(col, Colors.black, .1)!]).createShader(b));
  }

  void _bead(Canvas c, Offset o, double r, Color col, {bool flat = false}) {
    c.drawCircle(o + Offset(0, r * .1), r, Paint()..color = const Color(0x2A3A2A18));
    c.drawCircle(o, r, Paint()..shader = RadialGradient(center: const Alignment(-.35, -.4), radius: flat ? 1.6 : 1, colors: [Color.lerp(col, Colors.white, flat ? .18 : .55)!, col, Color.lerp(col, Colors.black, flat ? .08 : .3)!], stops: const [0, .45, 1]).createShader(Rect.fromCircle(center: o, radius: r)));
  }

  void _label(Canvas c, Offset o, String t, double size) {
    final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: 'Andika', fontWeight: FontWeight.w700, fontSize: size * .72, color: LrColors.ink)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  void _waves(Canvas c, Rect q, double k, Color col) {
    final s = q.width;
    for (var i = 0; i < 7; i++) {
      final h = s * .5 * k * const [.25, .5, .8, 1, .8, .5, .25][i];
      c.drawLine(Offset(q.center.dx + (i - 3) * s * .065, q.center.dy - h / 2), Offset(q.center.dx + (i - 3) * s * .065, q.center.dy + h / 2), _line(col, s * .03));
    }
  }

  void _golden(Canvas c, Rect q, String k) {
    final s = q.width;
    void bead(Offset o, double r) => _bead(c, o, r, MaterialColors.golden);
    switch (k) {
      case 'unit':
        bead(q.center, s * .06);
      case 'ten':
        for (var i = 0; i < 10; i++) {
          bead(Offset(q.center.dx, q.top + s * (.05 + i * .1)), s * .047);
        }
      case 'hundred':
        for (var i = 0; i < 100; i++) {
          bead(Offset(q.left + s * (.05 + (i % 10) * .1), q.top + s * (.05 + (i ~/ 10) * .1)), s * .047);
        }
      default: // A cube of ten hundreds, seen from the front corner.
        const u = .068;
        for (var d = 9; d > 0; d--) {
          final o = Offset(d * .03, -d * .03) * s;
          for (var i = 0; i < 10; i++) {
            bead(q.bottomLeft + o + Offset((i + .7) * u, -.7 * u - 9 * u) * s, s * .032);
            bead(q.bottomLeft + o + Offset(.7 * u + 9 * u, -(i + .7) * u) * s, s * .032);
          }
        }
        for (var i = 0; i < 100; i++) {
          bead(q.bottomLeft + Offset((i % 10 + .7) * u, -(i ~/ 10 + .7) * u) * s, s * .032);
        }
    }
  }

  void _pattern(Canvas c, Rect q, String k, Color col) {
    final s = q.width, dark = Color.lerp(col, Colors.black, .22)!, light = Color.lerp(col, Colors.white, .38)!;
    c.drawRect(q, Paint()..color = col);
    final rnd = math.Random(5);
    switch (k) {
      case 'stripes' || 'road' || 'lines' || 'ribs':
        for (var y = .06; y < 1; y += k == 'ribs' ? .07 : .17) {
          c.drawLine(q.topLeft + Offset(0, y * s), q.topRight + Offset(0, y * s), _line(k == 'ribs' ? dark : light, s * (k == 'ribs' ? .022 : .055)));
        }
      case 'dots':
        for (var i = 0; i < 36; i++) {
          c.drawCircle(q.topLeft + Offset((i % 6 + (i ~/ 6) % 2 * .5 + .2) / 6, (i ~/ 6 + .5) / 6) * s, s * .035, Paint()..color = light);
        }
      case 'checks' || 'weave':
        final n = k == 'weave' ? 12 : 6;
        for (var i = 0; i < n * n; i++) {
          if ((i ~/ n + i % n).isOdd) c.drawRect(q.topLeft + Offset(i % n / n, i ~/ n / n) * s & Size(s / n, s / n), Paint()..color = k == 'weave' ? dark : light);
        }
      case 'zigzag' || 'water' || 'knit':
        final n = k == 'knit' ? 9 : 5;
        for (var j = 0; j < n + 1; j++) {
          final path = Path()..moveTo(q.left, q.top + j * s / n);
          for (var i = 1; i <= n * 2; i++) {
            path.lineTo(q.left + i * s / n / 2, q.top + (j + (i.isOdd ? .5 : 0)) * s / n);
          }
          c.drawPath(path, _line(k == 'knit' ? dark : light, s * .03)..strokeJoin = StrokeJoin.round);
        }
      case 'soil' || 'grass' || 'fur':
        for (var i = 0; i < 90; i++) {
          final o = q.topLeft + Offset(rnd.nextDouble(), rnd.nextDouble()) * s;
          k == 'soil' ? c.drawCircle(o, s * .018, Paint()..color = i.isEven ? dark : light) : c.drawLine(o, o + Offset(rnd.nextDouble() * .06 - .03, -.12) * s, _line(i.isEven ? dark : light, s * .012));
        }
    }
  }

  void _sock(Canvas c, Rect q) {
    final s = q.width;
    Offset o(double x, double y) => q.topLeft + Offset(x, y) * s;
    final path = Path()
      ..moveTo(o(.3, .06).dx, o(0, .06).dy)
      ..lineTo(o(.64, 0).dx, o(0, .06).dy)
      ..lineTo(o(.64, 0).dx, o(0, .5).dy)
      ..quadraticBezierTo(o(.66, 0).dx, o(0, .62).dy, o(.8, 0).dx, o(0, .68).dy)
      ..quadraticBezierTo(o(1.02, 0).dx, o(0, .8).dy, o(.84, 0).dx, o(0, .92).dy)
      ..lineTo(o(.46, 0).dx, o(0, .92).dy)
      ..quadraticBezierTo(o(.28, 0).dx, o(0, .88).dy, o(.3, 0).dx, o(0, .68).dy)
      ..close();
    final col = hex(p[2]);
    c.drawPath(path.shift(Offset(0, s * .02)), Paint()..color = const Color(0x2A3A2A18));
    c.save();
    c.clipPath(path);
    _pattern(c, q, p[1], col);
    c.drawRect(o(0, .04) & Size(s, s * .13), Paint()..color = Color.lerp(col, Colors.black, .16)!);
    c.restore();
    c.drawPath(path, _line(Color.lerp(col, Colors.black, .4)!.withValues(alpha: .5), s * .012));
  }

  void _continent(Canvas c, Rect q) {
    final shapes = content?.continents[p[1]];
    if (shapes == null) return;
    drawContinent(c, shapes, q, content!.mapAspect, outline ? const Color(0xFFC9B797) : hex(p[2]));
  }

  void _plant(Canvas c, Rect q, String part) {
    final s = q.width;
    Offset o(double x, double y) => q.topLeft + Offset(x, y) * s;
    Color k(String n, Color on) => part == 'all' || part == n ? on : const Color(0xFFD8D0C0);
    c.drawRect(Rect.fromPoints(o(0, .7), o(1, .98)), Paint()..color = part == 'root' || part == 'all' ? const Color(0xFFE4D3BB) : const Color(0xFFEFE8DA));
    final root = _line(k('root', const Color(0xFF9A6A3E)), s * .025);
    for (final (x, y) in const [(-.22, .22), (-.1, .27), (0, .28), (.12, .25), (.24, .2)]) {
      c.drawPath(Path()..moveTo(o(.5, .7).dx, o(.5, .7).dy)..quadraticBezierTo(o(.5 + x * .3, .8).dx, o(0, .78).dy, o(.5 + x, 0).dx, o(0, .7 + y).dy), root);
    }
    c.drawLine(o(.5, .71), o(.5, .26), _line(k('stem', const Color(0xFF5E8E3E)), s * .035));
    for (final m in const [-1, 1]) {
      final y = m < 0 ? .54 : .45;
      final leaf = Path()..moveTo(o(.5, y).dx, o(.5, y).dy)..quadraticBezierTo(o(.5 + m * .12, 0).dx, o(0, y - .16).dy, o(.5 + m * .34, 0).dx, o(0, y - .1).dy)..quadraticBezierTo(o(.5 + m * .2, 0).dx, o(0, y + .06).dy, o(.5, 0).dx, o(0, y).dy);
      c.drawPath(leaf, Paint()..color = k('pleaf', const Color(0xFF7DAF4C)));
    }
    for (var i = 0; i < 8; i++) {
      c.save();
      c.translate(o(.5, .19).dx, o(.5, .19).dy);
      c.rotate(i * math.pi / 4);
      c.drawOval(Rect.fromCenter(center: Offset(0, -s * .1), width: s * .08, height: s * .13), Paint()..color = k('pflower', const Color(0xFFD9809B)));
      c.restore();
    }
    c.drawCircle(o(.5, .19), s * .05, Paint()..color = k('pflower', const Color(0xFFE3B840)));
  }
}

/// Bounds of a continent on the unit map.
Rect continentBounds(List<List<Offset>> shapes) {
  var r = shapes.first.first & Size.zero;
  for (final s in shapes) {
    for (final o in s) {
      r = r.expandToInclude(o & Size.zero);
    }
  }
  return r;
}

/// Draws [shapes] (unit map coordinates) filling [q], keeping true proportions.
void drawContinent(Canvas c, List<List<Offset>> shapes, Rect q, double aspect, Color col) {
  final b = continentBounds(shapes), w = b.width * aspect, h = b.height, k = math.min(q.width / w, q.height / h);
  Offset m(Offset o) => q.center + Offset((o.dx - b.center.dx) * aspect * k, (o.dy - b.center.dy) * k);
  final path = Path();
  for (final s in shapes) {
    path.addPolygon([for (final o in s) m(o)], true);
  }
  c.drawPath(path, Paint()..color = col);
  c.drawPath(path, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = math.max(1, k * .004)..strokeJoin = StrokeJoin.round);
}
