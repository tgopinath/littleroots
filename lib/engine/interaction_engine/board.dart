import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../activity_engine/controller.dart';
import 'board_layout.dart';
import 'board_logic.dart';
import 'face.dart';

/// Pieces and places. Owns every way of moving a piece: drag (many fingers at once), tap then tap, keyboard, switch and screen reader.
class Board extends ConsumerStatefulWidget {
  const Board({super.key, required this.spec, required this.controller});
  final BoardSpec spec;
  final ActivityController controller;
  @override
  ConsumerState<Board> createState() => BoardState();
}

class BoardState extends ConsumerState<Board> {
  late BoardLogic logic = BoardLogic(widget.spec);
  final _drag = <String, Offset>{}; // centre of each piece being carried
  String? _picked, _showing;
  int _tries = 0;
  BoardLayout _layout = BoardLayout();
  bool _demo = false;

  @visibleForTesting
  BoardLayout get layout => _layout;

  @override
  void initState() {
    super.initState();
    widget.controller.demo = _playDemo;
  }

  String get _lang => widget.spec.config['wordsLang'] as String? ?? ref.read(langProvider);
  String Function(String) get _tr => ref.read(trProvider);

  void _say(String s) => SemanticsService.sendAnnouncement(View.of(context), s, TextDirection.ltr);

  void _touch(Piece p) {
    final audio = ref.read(audioProvider), s = p.face.sound;
    if (s != null) {
      audio.play(s, gain: 1.3);
    } else if (widget.controller.speakNames) {
      audio.speak(p.face.spoken(ref.read(contentProvider), _lang), _lang);
    }
  }

  void _drop(String id, String? slot, {Offset? at}) {
    final audio = ref.read(audioProvider);
    if (slot == null) {
      logic.take(id);
    } else {
      final r = logic.place(id, slot, index: at != null && logic.spec.type == 'stack' ? _layout.stackIndex(logic, at, id) : null);
      if (r == Placed.placed) {
        _tries = 0;
        audio.play('place', gain: .7);
        _say('${logic.piece(id).face.name(ref.read(contentProvider), _lang)} ${_tr('placed')}');
        if (widget.spec.config['speak'] == true) audio.speak('${logic.contents[slot]!.length}', _lang);
      } else {
        // The material itself says no: the piece simply does not go in.
        audio.play('tap', gain: .4);
        if (++_tries >= 3) widget.controller.hint = 'see_how';
      }
    }
    widget.controller.touched();
    _check();
  }

  void _check() {
    final c = widget.controller;
    c.ready = logic.ready;
    if (logic.unsettled) {
      c.hint = logic.spec.type == 'count' ? 'look_again' : 'look_again';
    } else if (_tries < 3) {
      c.hint = logic.spec.type == 'count' && logic.spec.config['total'] == null && logic.spec.slots.every((s) => logic.contents[s.id]!.length >= s.want!) && logic.loose.isNotEmpty ? 'left_over' : null;
    }
    setState(() {});
  }

  void _tapPiece(Piece p) {
    if (_demo || logic.fixed(p.id)) return;
    final inSlot = logic.slotOf(p.id);
    if (_picked != null && _picked != p.id && inSlot != null) return _tapSlot(inSlot);
    _touch(p);
    setState(() => _picked = _picked == p.id ? null : p.id);
    if (_picked != null) _say('${p.face.name(ref.read(contentProvider), _lang)} ${_tr('picked')}');
  }

  void _tapSlot(String slot) {
    if (_demo) return;
    final p = _picked;
    if (p == null) {
      final f = logic.spec.slots.firstWhere((s) => s.id == slot).face;
      if (f?.sound != null) ref.read(audioProvider).play(f!.sound!, gain: 1.3);
      if (f != null && f.sound == null && widget.controller.speakNames) ref.read(audioProvider).speak(f.spoken(ref.read(contentProvider), _lang), _lang);
      return;
    }
    _picked = null;
    _drop(p, slot);
  }

  /// Shows the first correct moves slowly, then puts the child's own work back exactly as it was.
  Future<void> _playDemo() async {
    if (_demo) return;
    final saved = {for (final e in logic.contents.entries) e.key: [...e.value]};
    setState(() {
      _demo = true;
      _picked = null;
      logic.reset();
    });
    final still = ref.read(accessProvider).still, pause = Duration(milliseconds: still ? 900 : 700);
    for (var i = 0; i < (logic.spec.type == 'stack' ? 3 : 2); i++) {
      await Future<void>.delayed(pause);
      final m = logic.nextMove();
      if (!mounted || m == null || m.slot == null) break;
      setState(() => _showing = m.piece);
      await Future<void>.delayed(pause);
      if (!mounted) return;
      setState(() => logic.place(m.piece, m.slot!));
      ref.read(audioProvider).play('place', gain: .5);
      await Future<void>.delayed(pause);
    }
    await Future<void>.delayed(pause);
    if (!mounted) return;
    setState(() {
      logic.contents
        ..clear()
        ..addAll(saved);
      _demo = false;
      _showing = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(accessProvider), content = ref.watch(contentProvider), lang = widget.spec.config['wordsLang'] as String? ?? ref.watch<String>(langProvider), tr = ref.watch(trProvider);
    final still = access.still || MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      _layout = BoardLayout.of(logic, size, left: access.left, content: content);
      final order = [...logic.spec.pieces]..sort((a, b) {
          int z(Piece p) => _drag.containsKey(p.id) || p.id == _showing ? 2 : _picked == p.id ? 1 : 0;
          return z(a) - z(b);
        });
      return Stack(clipBehavior: Clip.none, children: [
        if (logic.spec.kind == 'map') Positioned.fill(child: CustomPaint(painter: _SeaPainter(_mapRect(size, content.mapAspect, access.left)))),
        if (logic.spec.type == 'build')
          Positioned.fromRect(rect: _layout.slots['picture']!, child: Semantics(image: true, label: '${logic.spec.config['label']}', child: GestureDetector(onTap: () => ref.read(audioProvider).speak('${logic.spec.config['label']}', 'en', slow: true), child: FaceView(Face('${logic.spec.config['face']}'))))),
        for (final s in logic.spec.slots)
          Positioned.fromRect(
            rect: _hitRect(_layout.slots[s.id]!),
            child: _SlotView(slot: s, layout: _layout, logic: logic, lang: lang, tr: tr, waiting: _picked != null, onTap: () => _tapSlot(s.id), contrast: access.contrast, labels: access.labels),
          ),
        for (final p in order)
          () {
            var r = _layout.pieces[p.id]!;
            final carried = _drag[p.id];
            if (carried != null) r = Rect.fromCenter(center: carried, width: r.width * 1.06, height: r.height * 1.06);
            final lifted = _picked == p.id || _showing == p.id && logic.slotOf(p.id) == null;
            if (lifted) r = r.translate(0, -8);
            return AnimatedPositioned.fromRect(
              key: ValueKey(p.id),
              rect: _hitRect(r),
              duration: carried != null || still ? Duration.zero : Duration(milliseconds: _demo ? 700 : 260),
              curve: Curves.easeOutCubic,
              child: _PieceView(
                piece: p,
                size: r.size,
                state: logic,
                name: p.face.name(content, lang),
                where: logic.slotOf(p.id) == null ? tr('tray') : tr('placed'),
                picked: lifted,
                fixed: logic.fixed(p.id),
                labels: access.labels || p.face.label != null && (logic.spec.type != 'sequence' || logic.spec.pieces.every((x) => x.face.label != null)) && logic.spec.type != 'stack' && p.face.kind != 't',
                contrast: access.contrast,
                onTap: () => _tapPiece(p),
                onStart: _demo || logic.fixed(p.id)
                    ? null
                    : () {
                        _touch(p);
                        setState(() {
                          _picked = null;
                          _drag[p.id] = _layout.pieces[p.id]!.center;
                        });
                      },
                onMove: (d) => setState(() => _drag[p.id] = (_drag[p.id] ?? r.center) + d),
                onEnd: () {
                  final c = _drag.remove(p.id);
                  if (c == null) return;
                  final slot = _layout.hit(c, _layout.pieces[p.id]!.size);
                  _drop(p.id, slot, at: c);
                },
                onCancel: () => setState(() => _drag.remove(p.id)),
              ),
            );
          }(),
      ]);
    });
  }

  Rect _mapRect(Size s, double aspect, bool left) {
    var r = _layout.slots.values.first;
    for (final x in _layout.slots.values) {
      r = r.expandToInclude(x);
    }
    return r.inflate(6);
  }
}

/// Small materials keep their true size but can still be touched comfortably.
Rect _hitRect(Rect r) => Rect.fromCenter(center: r.center, width: math.max(r.width, 48), height: math.max(r.height, r.width > 90 ? 26 : 44));

class _SeaPainter extends CustomPainter {
  _SeaPainter(this.r);
  final Rect r;
  @override
  void paint(Canvas c, Size s) => c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(16)), Paint()..color = const Color(0xFFCFE0E6));
  @override
  bool shouldRepaint(_SeaPainter o) => o.r != r;
}

class _SlotView extends StatelessWidget {
  const _SlotView({required this.slot, required this.layout, required this.logic, required this.lang, required this.tr, required this.waiting, required this.onTap, required this.contrast, required this.labels});
  final Slot slot;
  final BoardLayout layout;
  final BoardLogic logic;
  final String lang;
  final String Function(String) tr;
  final bool waiting, contrast, labels;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final box = _hitRect(layout.slots[slot.id]!), r = layout.slots[slot.id]!.shift(-box.topLeft), hole = layout.holes[slot.id]!.shift(-box.topLeft), type = logic.spec.type;
    final content = ProviderScope.containerOf(context).read(contentProvider);
    final n = logic.spec.slots.indexOf(slot) + 1, inside = logic.contents[slot.id]!;
    final name = slot.label?[lang] ?? slot.face?.name(content, lang) ?? '${tr('place')} $n';
    final ring = waiting ? LrColors.forest : (contrast ? LrColors.ink : LrColors.wood.withValues(alpha: .55));
    Widget at(Rect x, Widget w) => Positioned.fromRect(rect: x, child: w);
    Widget well(Rect x, {double radius = 14}) => at(x, DecoratedBox(decoration: BoxDecoration(color: const Color(0xFFEBDFC9), borderRadius: BorderRadius.circular(radius), border: Border.all(color: ring, width: waiting ? 3 : 1.5))));
    Widget caption(Rect x, String t) => at(x, Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4), style: Theme.of(context).textTheme.titleMedium))));
    final kids = <Widget>[
      if (type == 'sort') ...[
        well(r),
        at(Rect.fromLTRB(r.left + 6, r.top + r.height * .02, r.right - 6, r.top + r.height * .27), FaceView(slot.face!, content: content)),
        caption(Rect.fromLTRB(r.left + 4, r.top + r.height * .27, r.right - 4, r.top + r.height * .41), name),
      ] else if (type == 'match' && logic.spec.kind == 'ten') ...[
        well(hole, radius: 4),
        at(Rect.fromLTRB(r.left, r.top, hole.left, r.bottom), CustomPaint(painter: StackPiecePainter('number_rods', int.parse(slot.face!.parts[1])))),
      ] else if (type == 'match') ...[
        at(Rect.fromLTWH(hole.left > r.center.dx ? r.left : r.right - r.height, r.top, r.height, r.height).deflate(3), Column(children: [Expanded(child: FaceView(slot.face!, content: content)), if (slot.face!.label != null && slot.face!.kind != 't' || labels) Text(slot.face!.name(content, lang), maxLines: 1, overflow: TextOverflow.fade, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 15, height: 1.2))])),
        well(hole),
      ] else if (type == 'fit') ...[
        if (logic.spec.kind == 'cylinders' || logic.spec.kind == 'shapes') at(r, DecoratedBox(decoration: BoxDecoration(color: LrColors.woodLight, borderRadius: BorderRadius.circular(logic.spec.kind == 'shapes' ? 10 : 4), border: Border.all(color: ring, width: waiting ? 3 : 1)))),
        at(hole, FaceView(slot.face!, outline: true, content: content)),
        if (waiting && logic.spec.kind != 'cylinders' && logic.spec.kind != 'shapes') at(r, DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: LrColors.forest.withValues(alpha: .6), width: 2)))),
      ] else if (type == 'count') ...[
        if (slot.want == 1 && logic.spec.slots.every((s) => s.want == 1)) ...[
          at(r, FaceView(slot.face!, content: content)),
          if (waiting) at(r, DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: LrColors.forest, width: 3)))),
        ] else ...[
          well(r),
          at(Rect.fromLTRB(r.left + 6, r.top + 4, r.right - 6, r.top + r.height * .34), FaceView(slot.face!, content: content)),
        ],
      ] else if (type == 'beads') ...[
        well(r),
        at(
          Rect.fromLTRB(r.left + 8, r.top + 6, r.right - 8, hole.top - 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (slot.face != null) AspectRatio(aspectRatio: 1, child: FaceView(slot.face!)),
            const SizedBox(width: 10),
            Flexible(child: FittedBox(child: Text('${logic.spec.kind == 'coins' ? '₹' : ''}${logic.spec.target}', style: Theme.of(context).textTheme.displaySmall))),
          ]),
        ),
      ] else ...[
        well(r),
        if (type == 'sequence' && inside.isEmpty && n == 1) at(r, const Icon(Icons.arrow_forward_rounded, color: LrColors.woodDark, size: 28)),
      ],
    ];
    return _Pressable(
      label: '$name, ${tr('place')}${inside.isEmpty ? '' : ', ${inside.length}'}',
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: kids),
    );
  }
}

class _PieceView extends StatelessWidget {
  const _PieceView({required this.piece, required this.size, required this.state, required this.name, required this.where, required this.picked, required this.fixed, required this.labels, required this.contrast, required this.onTap, required this.onStart, required this.onMove, required this.onEnd, required this.onCancel});
  final Piece piece;
  final Size size;
  final BoardLogic state;
  final String name, where;
  final bool picked, fixed, labels, contrast;
  final VoidCallback onTap, onEnd, onCancel;
  final VoidCallback? onStart;
  final void Function(Offset) onMove;

  @override
  Widget build(BuildContext context) {
    final content = ProviderScope.containerOf(context).read(contentProvider), k = piece.face.kind, card = k == 't' || k == 'f';
    Widget w = k == 'stack' ? CustomPaint(painter: StackPiecePainter(piece.face.parts[1], piece.size), size: size) : FaceView(piece.face, content: content);
    final rod = k == 'rod' && state.spec.kind == 'ten';
    if (rod) w = CustomPaint(painter: StackPiecePainter('number_rods', int.parse(piece.face.parts[1])), size: size);
    if (card) w = DecoratedBox(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: LrColors.wood)), child: w);
    if (labels && !rod && k != 't' && k != 'f' && k != 'stack' && size.width > 56) {
      w = Column(children: [Expanded(child: w), FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 15, height: 1.25)))]);
    }
    if (picked || contrast) {
      w = DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(borderRadius: BorderRadius.circular(k == 'stack' ? 2 : 14), border: Border.all(color: picked ? LrColors.forest : LrColors.ink, width: picked ? 3 : 1.5)), child: w);
    }
    if (fixed) return Semantics(label: name, child: Center(child: SizedBox.fromSize(size: size, child: w)));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down, // the piece stays under the finger from the first moment
      onPanStart: onStart == null ? null : (_) => onStart!(),
      onPanUpdate: (d) => onMove(d.delta),
      onPanEnd: (_) => onEnd(),
      onPanCancel: onCancel,
      child: _Pressable(label: '$name, $where', selected: picked, onTap: onTap, child: Center(child: SizedBox.fromSize(size: size, child: w))),
    );
  }
}

/// Tap, keyboard, switch and screen-reader activation with a visible focus ring.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.label, required this.onTap, required this.child, this.selected = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _focus = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        onTap: widget.onTap,
        excludeSemantics: true,
        child: FocusableActionDetector(
          onShowFocusHighlight: (f) => setState(() => _focus = f),
          shortcuts: const {SingleActivator(LogicalKeyboardKey.space): ActivateIntent(), SingleActivator(LogicalKeyboardKey.enter): ActivateIntent()},
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: _focus ? Border.all(color: LrColors.forest, width: 3) : null), child: widget.child),
          ),
        ),
      );
}

/// Tower, stair and rods. One colour per material; only the dimension being learned changes.
class StackPiecePainter extends CustomPainter {
  StackPiecePainter(this.kind, this.n);
  final String kind;
  final int n;
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    void block(Rect b, Color col) {
      c.drawRect(b, Paint()..color = col);
      final e = math.min(3.0, b.shortestSide * .12);
      c.drawRect(Rect.fromLTWH(b.left, b.top, b.width, e), Paint()..color = Colors.white.withValues(alpha: .28));
      c.drawRect(Rect.fromLTWH(b.left, b.bottom - e, b.width, e), Paint()..color = Colors.black.withValues(alpha: .13));
    }

    switch (kind) {
      case 'pink_tower':
        block(r, MaterialColors.pinkTower);
      case 'brown_stair':
        block(r, MaterialColors.brownStair);
      case 'red_rods':
        block(r, MaterialColors.redRod);
      default:
        for (var i = 0; i < n; i++) {
          block(Rect.fromLTWH(s.width / n * i, 0, s.width / n, s.height), i.isEven ? MaterialColors.redRod : MaterialColors.blueRod);
        }
    }
  }

  @override
  bool shouldRepaint(StackPiecePainter o) => o.kind != kind || o.n != n;
}
