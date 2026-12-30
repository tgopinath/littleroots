import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../activity_engine/content.dart';
import '../interaction_engine/face.dart';
import 'common.dart';

/// The three-period lesson: naming, recognising, recalling. The child chooses the period; nothing moves on by itself.
class LessonActivity extends ActivityBody {
  const LessonActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<LessonActivity> createState() => _LessonState();
}

typedef _Card = ({Face face, String name, String say, String? lang});

class _LessonState extends ActivityBodyState<LessonActivity> {
  final _rnd = math.Random(3);
  int _period = 0, _at = 0;
  int? _touched;
  bool _shown = false;
  final _seen = <int>{};

  Content get _c => ref.read(contentProvider);
  late final List<_Card> cards = [
    for (final j in cfg['cards'] as List)
      () {
        final f = Face.of(j as Object), n = f.name(_c, lang);
        return (face: f, name: n, say: f.say ?? n, lang: f.lang);
      }()
  ];

  Future<void> _name(int i) => say(cards[i].say, l: cards[i].lang);
  void _see(int i) {
    _seen.add(i);
    ctl.touched();
    if (_seen.length == cards.length) ctl.ready = true;
  }

  void _touch(int i) {
    setState(() => _touched = i);
    if (_period == 0) {
      _see(i);
      _at = i;
      _name(i);
    } else {
      // Hearing the name of what was touched is the feedback. The question simply stays.
      _name(i);
      if (i == _at) _see(i);
    }
  }

  void _setPeriod(int p) {
    setState(() {
      _period = p;
      _shown = false;
      _touched = null;
      if (p > 0) _next(speak: false);
    });
    if (p == 1) say('${tr('show_me')}: ${cards[_at].say}');
    if (p == 2) say(tr('what_is'));
  }

  void _next({bool speak = true}) {
    var n = _rnd.nextInt(cards.length);
    if (n == _at) n = (n + 1) % cards.length;
    setState(() {
      _at = n;
      _shown = false;
      _touched = null;
    });
    if (speak) _period == 1 ? say('${tr('show_me')}: ${cards[_at].say}') : say(tr('what_is'));
  }

  @override
  Future<void> demo() async {
    for (var i = 0; i < math.min(2, cards.length); i++) {
      if (!mounted) return;
      setState(() => _touched = i);
      await say('${tr('this_is')}: ${cards[i].say}');
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (mounted) setState(() => _touched = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme, plain = cfg['plain'] == true;
    Widget card(int i, {bool name = true}) => FocusTap(
          label: _period == 1 ? '${i + 1}' : cards[i].name,
          selected: _touched == i,
          onTap: () => _touch(i),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5DAC4))),
            padding: const EdgeInsets.all(8),
            child: Column(children: [
              Expanded(child: FaceView(cards[i].face, content: _c)),
              if (name) FittedBox(fit: BoxFit.scaleDown, child: Text(cards[i].name, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5), style: t.titleMedium)),
            ]),
          ),
        );
    return Column(children: [
      if (!plain)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            for (final (i, (k, ic)) in const [('name_it', Icons.hearing_rounded), ('find_it', Icons.touch_app_outlined), ('say_it', Icons.record_voice_over_outlined)].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: KidButton(label: tr(k), icon: ic, compact: true, selected: _period == i, showLabel: MediaQuery.sizeOf(context).width > 480, onTap: () => _setPeriod(i))),
            ],
          ]),
        ),
      if (_period == 1)
        Row(children: [
          Expanded(child: Text('${tr('show_me')}: ${cards[_at].name}', style: t.titleLarge)),
          KidButton(label: tr('again'), icon: Icons.volume_up_outlined, showLabel: false, onTap: () => say('${tr('show_me')}: ${cards[_at].say}')),
          const SizedBox(width: 8),
          KidButton(label: tr('another'), icon: Icons.arrow_forward_rounded, showLabel: false, onTap: _next),
        ]),
      Expanded(
        child: _period == 2
            ? Column(children: [
                Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Semantics(image: true, label: tr('what_is'), child: FaceView(cards[_at].face, content: _c)))),
                AnimatedOpacity(opacity: _shown ? 1 : 0, duration: ms(200), child: Text(_shown ? cards[_at].name : ' ', style: t.headlineMedium)),
                const SizedBox(height: 8),
                Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                  KidButton(
                      label: tr('i_said_it'),
                      icon: Icons.volume_up_outlined,
                      onTap: () {
                        setState(() => _shown = true);
                        _see(_at);
                        _name(_at);
                      }),
                  KidButton(label: tr('another'), icon: Icons.arrow_forward_rounded, onTap: _next),
                ]),
              ])
            : LayoutBuilder(builder: (_, b) {
                final g = gridIn(Offset.zero & b.biggest, cards.length, _period == 0 ? .92 : 1, max: 230);
                return Stack(children: [for (var i = 0; i < cards.length; i++) Positioned.fromRect(rect: g[i].deflate(5), child: card(i, name: _period == 0))]);
              }),
      ),
    ]);
  }
}

/// Turn two cards and look for a pair. Cards stay up until the child turns the next one.
class MemoryActivity extends ActivityBody {
  const MemoryActivity({super.key, required super.config, required super.controller});
  @override
  ConsumerState<MemoryActivity> createState() => _MemoryState();
}

class _MemoryState extends ActivityBodyState<MemoryActivity> {
  late final List<Face> deck = [for (final f in cfg['faces'] as List) ...[Face.of(f as Object), Face.of(f)]]..shuffle(math.Random(DateTime.now().millisecond));
  final _open = <int>[], _found = <int>{};

  void _turn(int i) {
    if (_found.contains(i) || _open.contains(i)) return;
    sound('paper');
    setState(() {
      if (_open.length == 2) _open.clear();
      _open.add(i);
      if (_open.length == 2 && deck[_open[0]].key == deck[_open[1]].key) {
        _found.addAll(_open);
        _open.clear();
      }
      ctl.touched();
      ctl.ready = _found.length == deck.length;
    });
  }

  @override
  Future<void> demo() async {
    final j = deck.lastIndexWhere((f) => f.key == deck[0].key), saved = [..._open];
    for (final i in [0, j]) {
      setState(() => i == 0 ? (_open..clear()..add(0)) : _open.add(j));
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
    }
    setState(() => _open..clear()..addAll(saved));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final g = gridIn(Offset.zero & b.biggest, deck.length, 1, max: 190), c = ref.read(contentProvider);
        return Stack(children: [
          for (var i = 0; i < deck.length; i++)
            Positioned.fromRect(
              rect: g[i].deflate(5),
              child: () {
                final up = _open.contains(i) || _found.contains(i);
                return FocusTap(
                  label: up ? deck[i].name(c, lang) : '${tr('place')} ${i + 1}',
                  onTap: () => _turn(i),
                  child: AnimatedSwitcher(
                    duration: ms(220),
                    child: Container(
                      key: ValueKey(up),
                      decoration: BoxDecoration(color: up ? Colors.white : LrColors.woodLight, borderRadius: BorderRadius.circular(18), border: Border.all(color: _found.contains(i) ? LrColors.sage : LrColors.wood, width: 2)),
                      padding: const EdgeInsets.all(10),
                      child: up ? FaceView(deck[i], content: c) : const Center(child: Icon(Icons.spa_outlined, color: LrColors.woodDark, size: 30)),
                    ),
                  ),
                );
              }(),
            ),
        ]);
      });
}
