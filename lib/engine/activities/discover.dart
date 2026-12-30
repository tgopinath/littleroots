import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../activity_engine/definition.dart';
import '../interaction_engine/face.dart';
import 'common.dart';

/// Predict, try, look. The prediction is only kept beside the result; it is never marked.
class PredictActivity extends ActivityBody {
  const PredictActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<PredictActivity> createState() => _PredictState();
}

class _PredictState extends ActivityBodyState<PredictActivity> {
  bool get water => cfg['kind'] == 'water';
  late final items = [for (final i in cfg['items'] as List) (face: Face.of((i as List)[0] as Object), yes: i[1] as bool)];
  int at = 0;
  bool? guess;
  bool tested = false;
  final _done = <int>{};

  void _pick(int i) => setState(() {
        at = i;
        guess = null;
        tested = false;
      });

  Future<void> _test() async {
    setState(() => tested = true);
    sound('place', gain: .6);
    _done.add(at);
    ctl.touched();
    if (_done.length >= 3) ctl.ready = true;
    await say(tr(_result(items[at].yes)));
  }

  String _result(bool y) => water ? (y ? 'it_floated' : 'it_sank') : (y ? 'it_pulled' : 'it_stayed');

  @override
  Future<void> demo() async {
    final keep = (at, guess, tested);
    _pick(1);
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    setState(() => guess = true);
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    setState(() => tested = true);
    await Future<void>.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;
    setState(() {
      at = keep.$1;
      guess = keep.$2;
      tested = keep.$3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(contentProvider), it = items[at];
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (_, b) {
          final s = b.biggest, k = math.min(s.width * .24, s.height * (water ? .32 : .6));
          final Offset pos;
          if (water) {
            pos = Offset(s.width / 2 - k / 2, !tested ? 4 : it.yes ? s.height * .42 - k * .55 : s.height - k - 10);
          } else {
            pos = Offset(tested && it.yes ? s.width * .5 - k * .62 : s.width * .16, s.height / 2 - k / 2);
          }
          return Stack(clipBehavior: Clip.none, children: [
            if (!water)
              AnimatedPositioned(duration: ms(700), left: s.width * (tested ? .5 : .6), top: s.height / 2 - k * .75, width: k * 1.5, height: k * 1.5, child: const RotatedBox(quarterTurns: 0, child: FaceView(Face('o:magnet')))),
            AnimatedPositioned(duration: ms(water && !it.yes ? 1300 : 800), curve: water ? Curves.easeInOut : Curves.easeIn, left: pos.dx, top: pos.dy, width: k, height: k, child: FaceView(it.face)),
            if (water) Positioned(left: s.width * .06, right: s.width * .06, top: s.height * .42, bottom: 0, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x779CC9DE), border: Border.all(color: const Color(0xFF8FB0BA), width: 4), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)))))),
          ]);
        }),
      ),
      SizedBox(
        height: 34,
        child: Center(child: FittedBox(child: Text(tested ? tr(_result(it.yes)) : it.face.name(c, lang), style: Theme.of(context).textTheme.titleLarge))),
      ),
      const SizedBox(height: 4),
      Row(children: [
        for (final y in const [true, false]) ...[
          Expanded(child: KidButton(label: tr(water ? (y ? 'think_float' : 'think_sink') : (y ? 'think_pull' : 'think_stay')), icon: MediaQuery.sizeOf(context).width < 420 ? null : y ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, compact: true, selected: guess == y, onTap: tested ? null : () => setState(() => guess = y))),
          const SizedBox(width: 8),
        ],
        KidButton(label: tr('test_it'), icon: Icons.science_outlined, compact: true, primary: guess != null && !tested, showLabel: MediaQuery.sizeOf(context).width > 520, onTap: tested ? null : _test),
      ]),
      const SizedBox(height: 6),
      SizedBox(
        height: 66,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = 0; i < items.length; i++) FocusTap(label: items[i].face.name(c, lang), selected: i == at, onTap: () => _pick(i), child: SizedBox.square(dimension: 64, child: Padding(padding: const EdgeInsets.all(6), child: FaceView(items[i].face)))),
        ]),
      ),
    ]);
  }
}

/// Things that change when turned slowly: a clock, the moon, the Earth.
class DialActivity extends ActivityBody {
  const DialActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<DialActivity> createState() => _DialState();
}

class _DialState extends ActivityBodyState<DialActivity> {
  String get kind => cfg['kind'] as String;
  late double v = kind == 'clock' ? 3 * 60 : 0; // minutes, or 0–1 of a cycle
  double _travel = 0;

  void _set(double n) {
    _travel += kind == 'clock' ? (n - v).abs() / 720 : (n - v).abs();
    setState(() => v = kind == 'clock' ? (n + 720) % 720 : n.clamp(0, 1));
    ctl.touched();
    if (_travel > .3) ctl.ready = true;
  }

  @override
  Future<void> demo() async {
    final keep = v;
    for (var i = 0; i <= 60; i++) {
      if (!mounted) return;
      setState(() => v = kind == 'clock' ? (180 + i * 2.0) % 720 : i / 60);
      await Future<void>.delayed(const Duration(milliseconds: 55));
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() => v = keep);
  }

  String get _words {
    if (kind == 'clock') {
      final m = v.round() % 60, h = (v.round() ~/ 60) % 12, hh = h == 0 ? 12 : h;
      if (m == 0) return lang == 'ta' ? '${tr('hour_oclock')} $hh' : '$hh ${tr('hour_oclock')}';
      return '$hh:${m.toString().padLeft(2, '0')}';
    }
    if (kind == 'moon') {
      final lit = (1 - math.cos(v * tau)) / 2;
      return tr(lit < .04 ? 'new_moon' : lit < .4 ? 'crescent' : lit < .6 ? 'half_moon' : lit < .96 ? 'gibbous' : 'full_moon');
    }
    return tr(math.cos(v * tau) > 0 ? 'day' : 'night');
  }

  @override
  Widget build(BuildContext context) {
    final step = kind == 'clock' ? 30.0 : .125;
    return Column(children: [
      Expanded(
        child: LayoutBuilder(builder: (_, b) {
          final s = b.biggest;
          return GestureDetector(
            onPanUpdate: (d) {
              if (kind == 'clock') {
                // Follow the finger round the face; five-minute steps keep the hands readable.
                final a = (d.localPosition - s.center(Offset.zero)).direction + math.pi / 2, m = ((a / tau * 60 + 60) % 60 / 5).round() * 5 % 60;
                var diff = m - v % 60;
                if (diff > 30) diff -= 60;
                if (diff < -30) diff += 60;
                if (diff != 0) _set(v + diff);
              } else {
                _set(v + d.delta.dx / s.width);
              }
            },
            child: Semantics(label: _words, value: _words, child: CustomPaint(size: Size.infinite, painter: _DialPainter(kind, v))),
          );
        }),
      ),
      SizedBox(height: 40, child: Center(child: FittedBox(child: Text(_words, style: Theme.of(context).textTheme.headlineMedium)))),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        KidButton(label: tr('back'), icon: Icons.chevron_left_rounded, showLabel: false, onTap: () => _set(kind == 'clock' ? v - step : v <= 0 ? 1 : v - step)),
        const SizedBox(width: 12),
        KidButton(label: tr('listen'), icon: Icons.volume_up_outlined, onTap: () => say(_words)),
        const SizedBox(width: 12),
        KidButton(label: tr('next'), icon: Icons.chevron_right_rounded, showLabel: false, onTap: () => _set(kind == 'clock' ? v + step : v >= 1 ? 0 : v + step)),
      ]),
    ]);
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.kind, this.v);
  final String kind;
  final double v;
  @override
  void paint(Canvas c, Size s) {
    final m = s.center(Offset.zero), r = s.shortestSide * .46;
    Paint line(Color col, double w) => Paint()..color = col..strokeWidth = w..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    void text(String t, Offset o, double z) {
      final p = TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: 'Andika', fontSize: z, color: LrColors.ink)), textDirection: TextDirection.ltr)..layout();
      p.paint(c, o - Offset(p.width / 2, p.height / 2));
    }

    switch (kind) {
      case 'clock':
        c.drawCircle(m, r, Paint()..color = LrColors.wood);
        c.drawCircle(m, r * .9, Paint()..color = const Color(0xFFFFFDF7));
        for (var i = 0; i < 60; i++) {
          final d = Offset.fromDirection(i * tau / 60 - math.pi / 2);
          c.drawLine(m + d * r * (i % 5 == 0 ? .8 : .84), m + d * r * .87, line(LrColors.inkSoft, i % 5 == 0 ? 3 : 1.2));
          if (i % 5 == 0) text('${i == 0 ? 12 : i ~/ 5}', m + d * r * .66, r * .17);
        }
        c.drawLine(m, m + Offset.fromDirection(v / 720 * tau - math.pi / 2, r * .42), line(MaterialColors.redRod, r * .055));
        c.drawLine(m, m + Offset.fromDirection(v % 60 / 60 * tau - math.pi / 2, r * .7), line(MaterialColors.blueRod, r * .035));
        c.drawCircle(m, r * .05, Paint()..color = LrColors.ink);
      case 'moon':
        c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(20)), Paint()..color = const Color(0xFF2F3A52));
        final rnd = math.Random(6);
        for (var i = 0; i < 40; i++) {
          c.drawCircle(Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height), .8 + rnd.nextDouble(), Paint()..color = const Color(0x99FFFFFF));
        }
        final k = r * .78, full = Rect.fromCircle(center: m, radius: k);
        c.drawCircle(m, k, Paint()..color = const Color(0xFF46506A));
        // The lit half plus or minus half an ellipse. Waxing is lit from the right, as seen from India and the northern sky.
        final waxing = v <= .5, x = math.cos(v * tau), lit = Path()..addArc(full, waxing ? -math.pi / 2 : math.pi / 2, math.pi);
        final oval = Path()..addOval(Rect.fromCenter(center: m, width: k * 2 * x.abs(), height: k * 2));
        final shape = Path.combine(x > 0 ? PathOperation.difference : PathOperation.union, lit, oval);
        c.drawPath(shape, Paint()..color = const Color(0xFFF1E7C6));
        c.save();
        c.clipPath(shape);
        for (final (o, q) in const [(Offset(.3, -.3), .2), (Offset(-.25, .1), .26), (Offset(.2, .4), .13), (Offset(-.35, -.4), .12), (Offset(.5, .1), .1)]) {
          c.drawCircle(m + o * k, q * k, Paint()..color = const Color(0x22806F48));
        }
        c.restore();
      default:
        final day = (math.cos(v * tau) + 1) / 2;
        c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(20)), Paint()..color = Color.lerp(const Color(0xFF2B344C), const Color(0xFFCDE2EA), day)!);
        final e = Offset(s.width * .67, s.height * .5), k = math.min(s.width * .26, s.height * .4), sun = Offset(s.width * .12, s.height * .5);
        c.drawCircle(sun, k * .42, Paint()..color = const Color(0xFFF1C95A));
        for (var i = -1; i <= 1; i++) {
          c.drawLine(sun + Offset(k * .5, i * k * .3), sun + Offset(k * .85, i * k * .5), line(const Color(0xAAF1C95A), 3));
        }
        final globe = Path()..addOval(Rect.fromCircle(center: e, radius: k));
        c.save();
        c.clipPath(globe);
        c.drawCircle(e, k, Paint()..color = const Color(0xFF7FAAC6));
        c.save();
        c.translate(e.dx, e.dy);
        c.rotate(-v * tau);
        for (final (o, q) in const [(Offset(-.6, .05), .42), (Offset(.45, -.4), .34), (Offset(.3, .5), .28)]) {
          c.drawOval(Rect.fromCenter(center: o * k, width: q * k * 1.5, height: q * k * 1.1), Paint()..color = const Color(0xFF86AC63));
        }
        c.restore();
        c.drawRect(Rect.fromLTRB(e.dx, e.dy - k, e.dx + k, e.dy + k), Paint()..color = const Color(0x88202A40)); // the side facing away
        c.restore();
        // A small house fixed to the turning Earth.
        c.save();
        c.translate(e.dx, e.dy);
        c.rotate(-v * tau - math.pi / 2);
        final h = Offset(0, -k), u = k * .16;
        c.drawRect(Rect.fromLTWH(h.dx - u / 2, h.dy - u * .8, u, u * .85), Paint()..color = const Color(0xFFE9D3B0));
        c.drawPath(Path()..addPolygon([h + Offset(-u * .75, -u * .75), h + Offset(0, -u * 1.5), h + Offset(u * .75, -u * .75)], true), Paint()..color = const Color(0xFFB5593F));
        c.drawRect(Rect.fromLTWH(h.dx - u * .16, h.dy - u * .6, u * .32, u * .32), Paint()..color = day < .5 ? const Color(0xFFFFE08A) : const Color(0xFF7D98A5));
        c.restore();
    }
  }

  @override
  bool shouldRepaint(_DialPainter o) => o.v != v;
}

/// A short scene with several kind choices. Every choice leads somewhere good; none is marked.
class SceneActivity extends ActivityBody {
  const SceneActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<SceneActivity> createState() => _SceneState();
}

class _SceneState extends ActivityBodyState<SceneActivity> {
  int at = 0;
  int? chosen, _pointed;
  List get scenes => cfg['scenes'] as List;
  final _seen = <int>{};

  void _choose(int i) {
    final ch = (scenes[at] as Map)['choices'][i] as Map;
    setState(() => chosen = i);
    _seen.add(at);
    ctl.touched();
    if (_seen.length == scenes.length) ctl.ready = true;
    say(Txt.of(ch['reply'])(lang));
  }

  @override
  Future<void> demo() async {
    // Reads the scene, then points to each choice in turn. None is presented as the right one.
    await say(Txt.of((scenes[at] as Map)['text'])(lang));
    await Future<void>.delayed(const Duration(milliseconds: 700));
    for (var i = 0; i < ((scenes[at] as Map)['choices'] as List).length; i++) {
      if (!mounted) return;
      setState(() => _pointed = i);
      await say(Txt.of((scenes[at] as Map)['choices'][i]['text'])(lang));
      await Future<void>.delayed(const Duration(milliseconds: 900));
    }
    if (mounted) setState(() => _pointed = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = scenes[at] as Map, choices = s['choices'] as List, t = Theme.of(context).textTheme;
    final picture = AnimatedSwitcher(duration: ms(300), child: FaceView(Face(chosen == null ? s['face'] as String : choices[chosen!]['face'] as String), key: ValueKey('$at-$chosen')));
    final words0 = Txt.of(chosen == null ? s['text'] : choices[chosen!]['reply'])(lang), big = MediaQuery.textScalerOf(context).scale(10) > 13;
    final listen = IconButton(iconSize: 30, constraints: const BoxConstraints(minWidth: 64, minHeight: 64), tooltip: tr('listen'), icon: const Icon(Icons.volume_up_outlined), onPressed: () => say(words0));
    final words = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // The words may grow with the reader's text size; the listen button then sits beside the picture instead.
      Row(children: [
        Expanded(child: Semantics(liveRegion: true, child: Text(words0, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6), style: big ? t.titleMedium : t.titleLarge))),
        if (!big) listen,
      ]),
      const SizedBox(height: 8),
      for (var i = 0; i < choices.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: KidButton(label: Txt.of(choices[i]['text'])(lang), picture: FaceView(Face(choices[i]['face'] as String)), selected: _pointed != null ? _pointed == i : chosen == i, onTap: () => _choose(i))),
      if (scenes.length > 1) Align(alignment: Alignment.centerRight, child: KidButton(label: tr('another'), icon: Icons.arrow_forward_rounded, onTap: () => setState(() {
            at = (at + 1) % scenes.length;
            chosen = null;
          }))),
    ]);
    return LayoutBuilder(
      builder: (_, b) => b.maxWidth > b.maxHeight * 1.1
          ? Row(children: [Expanded(flex: 2, child: Padding(padding: const EdgeInsets.all(8), child: big ? Stack(children: [Positioned.fill(child: picture), Positioned(right: 0, bottom: 0, child: listen)]) : picture)), const SizedBox(width: 16), Expanded(flex: 3, child: Center(child: SingleChildScrollView(child: words)))])
          : Column(children: [Expanded(child: Padding(padding: const EdgeInsets.all(8), child: big ? Stack(children: [Positioned.fill(child: picture), Positioned(right: 0, bottom: 0, child: listen)]) : picture)), ConstrainedBox(constraints: BoxConstraints(maxHeight: b.maxHeight * .68), child: SingleChildScrollView(child: words))]),
    );
  }
}
