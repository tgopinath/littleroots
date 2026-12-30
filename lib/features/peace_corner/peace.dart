import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/state.dart';
import '../../core/audio/audio.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activities/common.dart';
import '../../shared/components/components.dart';

const _rooms = [('breathe', 'cloud'), ('flower_breath', 'flower'), ('sounds', 'rain'), ('watching', 'fallenleaf'), ('feelings', 'calm'), ('stretch', 'tree'), ('silence', 'diya'), ('calm_stories', 'books')];

/// A quiet place. It is always open, never a punishment and never suggested because of "bad" behaviour.
class PeacePage extends ConsumerWidget {
  const PeacePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ColoredBox(
        color: const Color(0xFFEFF2EA),
        child: Column(children: [
          const PlaceHeader('peace'),
          Expanded(
            child: CustomScrollView(slivers: [
              TrayGrid(children: [for (final (k, pic) in _rooms) TrayCard(label: ref.watch(trProvider)(k), face: ObjectImage(pic), tint: LrColors.dustyBlue, onTap: () => context.push(k == 'calm_stories' ? '/stories' : '/peace/$k'))]),
            ]),
          ),
        ]),
      );
}

class PeaceRoom extends ConsumerStatefulWidget {
  const PeaceRoom({super.key, required this.kind});
  final String kind;
  @override
  ConsumerState<PeaceRoom> createState() => _PeaceRoomState();
}

class _PeaceRoomState extends ConsumerState<PeaceRoom> with SingleTickerProviderStateMixin {
  // Four seconds in, six out: an easy, unforced rhythm. Nothing asks a child to hold their breath.
  late final _breath = AnimationController(vsync: this, duration: const Duration(seconds: 10));
  late final AudioService _audio;
  int _at = 0;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioProvider);
  }

  @override
  void dispose() {
    _audio.quiet();
    _breath.dispose();
    super.dispose();
  }

  void _toggle() => setState(() {
        _on = !_on;
        _on ? _breath.repeat() : _breath.stop();
      });

  String get _spoken => switch (widget.kind) {
        'breathe' || 'flower_breath' => '${_tr('breathe_in')}. ${_tr('breathe_out')}.',
        'feelings' => _tr(_feelings[_at].$1),
        'stretch' => _tr('stretch${_at + 1}'),
        'silence' => _tr('silence_say'),
        'watching' => _tr('watch_leaf'),
        _ => _tr(widget.kind),
      };
  String _tr(String k) => ref.read(trProvider)(k);
  static const _feelings = [('feel_happy', 'happy'), ('feel_sad', 'sad'), ('feel_angry', 'angry'), ('feel_worried', 'worried'), ('feel_calm', 'calm'), ('feel_surprised', 'surprised')];
  static const _stretches = ['tree', 'butterfly', 'acorn', 'leaves'];

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider), t = Theme.of(context).textTheme, still = ref.watch(accessProvider).still || MediaQuery.disableAnimationsOf(context);
    final big = t.headlineMedium!.copyWith(fontWeight: FontWeight.w400);
    final Widget body = switch (widget.kind) {
      'breathe' || 'flower_breath' => AnimatedBuilder(
          animation: _breath,
          builder: (_, _) {
            final v = _breath.value, inn = v < .4, x = Curves.easeInOut.transform(inn ? v / .4 : 1 - (v - .4) / .6);
            return Column(children: [
              Expanded(child: Semantics(image: true, label: tr(widget.kind), child: CustomPaint(size: Size.infinite, painter: widget.kind == 'breathe' ? _BreathPainter(still ? .6 : x) : _FlowerPainter(still ? .6 : x)))),
              Text(_on ? tr(inn ? 'breathe_in' : 'breathe_out') : ' ', style: big),
              const SizedBox(height: 14),
              KidButton(label: tr(_on ? 'stop' : 'start'), icon: _on ? Icons.stop_rounded : Icons.play_arrow_rounded, primary: !_on, onTap: _toggle),
            ]);
          }),
      'sounds' => ValueListenableBuilder(
          valueListenable: _audio.loopName,
          builder: (_, now, _) => LayoutBuilder(builder: (_, b) {
                final row = b.maxWidth > b.maxHeight;
                final kids = [
                  for (final (k, id, pic) in const [('rain_s', 'rain', 'umbrella'), ('birds_s', 'birds', 'nest'), ('ocean_s', 'ocean', 'wave')])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: FocusTap(
                          label: '${tr(k)}. ${tr(now == id ? 'stop' : 'play')}',
                          radius: 26,
                          selected: now == id,
                          onTap: () => now == id ? _audio.stopLoop() : _audio.startLoop(id),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(color: now == id ? const Color(0xFFDDE6D3) : Colors.white, borderRadius: BorderRadius.circular(26)),
                            padding: const EdgeInsets.all(14),
                            child: Column(children: [
                              Expanded(child: ObjectImage(pic)),
                              Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(now == id ? Icons.stop_rounded : Icons.play_arrow_rounded), const SizedBox(width: 6), Flexible(child: Text(tr(k), style: t.titleLarge))]),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ];
                return row ? Row(children: kids) : Column(children: kids);
              })),
      'watching' => _Leaves(still: still),
      'feelings' => Column(children: [
          Expanded(child: AnimatedSwitcher(duration: motion(ref, context), child: ObjectImage(_feelings[_at].$2, key: ValueKey(_at)))),
          Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Narrow(child: Text(tr(_feelings[_at].$1), textAlign: TextAlign.center, style: t.titleLarge!.copyWith(fontWeight: FontWeight.w400)))),
          SizedBox(
            height: 84,
            child: Center(
              child: ListView(scrollDirection: Axis.horizontal, shrinkWrap: true, children: [
                for (var i = 0; i < 6; i++) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FocusTap(label: ref.watch(contentProvider).names[_feelings[i].$2]?.call(ref.watch(langProvider)) ?? _feelings[i].$2, selected: i == _at, onTap: () => setState(() => _at = i), child: SizedBox.square(dimension: 78, child: Padding(padding: const EdgeInsets.all(6), child: ObjectImage(_feelings[i].$2))))),
              ]),
            ),
          ),
        ]),
      'stretch' => Column(children: [
          Expanded(flex: 2, child: AnimatedSwitcher(duration: motion(ref, context), child: ObjectImage(_stretches[_at], key: ValueKey(_at)))),
          const SizedBox(height: 14),
          Flexible(child: SingleChildScrollView(child: Text(tr('stretch${_at + 1}'), textAlign: TextAlign.center, style: big))),
          const SizedBox(height: 16),
          KidButton(label: tr(_at == 3 ? 'again' : 'next'), icon: _at == 3 ? Icons.replay_rounded : Icons.arrow_forward_rounded, onTap: () => setState(() => _at = (_at + 1) % 4)),
        ]),
      // The bell opens and closes the quiet. There is no clock: the child decides when it is over.
      _ => Column(children: [
          Expanded(flex: 2, child: AnimatedOpacity(opacity: _on ? 1 : .75, duration: motion(ref, context), child: const ObjectImage('diya'))),
          const SizedBox(height: 14),
          Flexible(child: SingleChildScrollView(child: Narrow(child: Text(_on ? ' ' : tr('silence_say'), textAlign: TextAlign.center, style: big)))),
          const SizedBox(height: 16),
          KidButton(
              label: tr(_on ? 'done' : 'start'),
              icon: Icons.notifications_none_rounded,
              primary: !_on,
              onTap: () {
                _audio.quiet();
                _audio.play('bell_soft');
                setState(() => _on = !_on);
              }),
        ]),
    };
    return Scaffold(
      backgroundColor: widget.kind == 'silence' && _on ? const Color(0xFFDCD7CB) : const Color(0xFFEFF2EA),
      body: SafeArea(
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 4), child: Semantics(header: true, child: Text(tr(widget.kind), textAlign: TextAlign.center, style: t.titleLarge))),
          Expanded(child: Padding(padding: const EdgeInsets.all(16), child: body)),
          WorkBar(returnLabel: 'back', onReturn: () => goBack(context, '/peace'), onListen: () => _audio.speak(_spoken, ref.read(langProvider))),
        ]),
      ),
    );
  }
}

class _BreathPainter extends CustomPainter {
  _BreathPainter(this.x);
  final double x;
  @override
  void paint(Canvas c, Size s) {
    final m = s.center(Offset.zero), r = s.shortestSide * (.2 + .24 * x);
    c.drawCircle(m, s.shortestSide * .45, Paint()..color = const Color(0x33A5BCCB));
    c.drawCircle(m, r * 1.05, Paint()..color = const Color(0x55A5BCCB));
    c.drawCircle(m, r * .82, Paint()..color = const Color(0xFFA9C2CE));
  }

  @override
  bool shouldRepaint(_BreathPainter o) => o.x != x;
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.x);
  final double x;
  @override
  void paint(Canvas c, Size s) {
    final m = s.center(Offset(0, -s.shortestSide * .06)), k = s.shortestSide * .42;
    c.drawPath(Path()..moveTo(m.dx, m.dy)..quadraticBezierTo(m.dx + k * .1, m.dy + k * .8, m.dx - k * .04, m.dy + k * 1.25), Paint()..color = const Color(0xFF7D9B63)..style = PaintingStyle.stroke..strokeWidth = k * .06..strokeCap = StrokeCap.round);
    for (final (n, len, col, turn) in const [(8, 1.0, Color(0xFFDDA0A6), 0.0), (8, .72, Color(0xFFEBBFC0), .39)]) {
      for (var i = 0; i < n; i++) {
        c.save();
        c.translate(m.dx, m.dy);
        c.rotate(i * math.pi * 2 / n + turn);
        final l = k * len * (.4 + .6 * x), w = k * .26 * (.35 + .65 * x);
        c.drawPath(Path()..moveTo(0, 0)..cubicTo(-w, -l * .4, -w * .8, -l, 0, -l)..cubicTo(w * .8, -l, w, -l * .4, 0, 0), Paint()..color = col);
        c.restore();
      }
    }
    c.drawCircle(m, k * .15, Paint()..color = const Color(0xFFE2B850));
  }

  @override
  bool shouldRepaint(_FlowerPainter o) => o.x != x;
}

/// Leaves falling slowly past a window. Touching the air stirs them a little.
class _Leaves extends StatefulWidget {
  const _Leaves({required this.still});
  final bool still;
  @override
  State<_Leaves> createState() => _LeavesState();
}

class _LeavesState extends State<_Leaves> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 40));
  double _wind = 0;
  @override
  void initState() {
    super.initState();
    if (!widget.still) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, b) => GestureDetector(
          onPanUpdate: (d) => _wind = (_wind + d.delta.dx * .4).clamp(-60, 60),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFDCE7E8), Color(0xFFF2EBD8)])),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) {
                  _wind *= .985;
                  final r = math.Random(5);
                  return Stack(children: [
                    for (var i = 0; i < 9; i++)
                      () {
                        final x0 = r.nextDouble(), p0 = r.nextDouble(), z = 44 + r.nextDouble() * 40, speed = 1 + r.nextInt(2), pic = const ['fallenleaf', 'mapleleaf', 'leaf'][i % 3];
                        final y = (_c.value * speed + p0) % 1, sway = math.sin(y * 9 + i) * 34;
                        return Positioned(left: x0 * (b.maxWidth - z) + sway + _wind * (.5 + p0), top: y * (b.maxHeight + z * 2) - z, width: z, height: z, child: Transform.rotate(angle: math.sin(y * 7 + i) * .9, child: ObjectImage(pic)));
                      }(),
                  ]);
                },
              ),
            ),
          ),
        ),
      );
}
