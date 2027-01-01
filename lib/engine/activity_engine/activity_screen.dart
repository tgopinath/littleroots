import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/audio/audio.dart';
import '../../core/database/database.dart';
import '../../core/theme/tokens.dart';
import '../../shared/components/components.dart';
import '../activities/common.dart';
import '../activities/creative.dart';
import '../activities/discover.dart';
import '../activities/lesson.dart';
import '../activities/practical.dart';
import '../activities/trace.dart';
import '../interaction_engine/board.dart';
import '../interaction_engine/board_logic.dart';
import '../interaction_engine/face.dart';
import 'controller.dart';
import 'definition.dart';

/// Chooses the interaction for a definition. New activities need only JSON; a new way of interacting is added here.
Widget buildInteraction(String type, Map<String, dynamic> config, ActivityController c, {Key? key}) => switch (type) {
      'trace' => TraceActivity(key: key, config: config, controller: c),
      'lesson' => LessonActivity(key: key, config: config, controller: c),
      'memory' => MemoryActivity(key: key, config: config, controller: c),
      'pour' => PourActivity(key: key, config: config, controller: c),
      'scrub' => ScrubActivity(key: key, config: config, controller: c),
      'frame' => FrameActivity(key: key, config: config, controller: c),
      'draw' => DrawActivity(key: key, config: config, controller: c),
      'mix' => MixActivity(key: key, config: config, controller: c),
      'music' => MusicActivity(key: key, config: config, controller: c),
      'predict' => PredictActivity(key: key, config: config, controller: c),
      'dial' => DialActivity(key: key, config: config, controller: c),
      'scene' => SceneActivity(key: key, config: config, controller: c),
      _ => Board(key: key, spec: BoardSpec.from(type, config), controller: c),
    };

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, required this.activity});
  final ActivityDefinition activity;
  @override
  ConsumerState<ActivityScreen> createState() => ActivityScreenState();
}

class ActivityScreenState extends ConsumerState<ActivityScreen> {
  ActivityDefinition get a => widget.activity;
  late final AppDatabase _db;
  late final AudioService _audio;
  late ActivityController ctl = _controller();
  final _watch = Stopwatch()..start();
  Future<String>? _session;
  int _round = 0, _run = 0, _demos = 0;
  bool _finished = false, _watching = false;

  ActivityController _controller() => ActivityController(speakNames: a.area == 'language')..addListener(_changed);

  void _changed() {
    if (ctl.ready) _finished = true;
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    // Kept in fields because dispose() may no longer use ref.
    _db = ref.read(dbProvider);
    _audio = ref.read(audioProvider);
    final p = ref.read(profileProvider);
    if (p != null) _session = _db.startSession(p.id, a.id);
  }

  @override
  void dispose() {
    // Written once, when the child leaves: how long, how often, whether it was completed. Never how many mistakes.
    final s = _watch.elapsed.inSeconds, d = _demos, r = _run, f = _finished;
    _session?.then((id) => _db.updateSession(id, seconds: s, demos: d, repeats: r, finished: f)).catchError((Object e) => debugPrint('session: $e'));
    unawaited(_audio.quiet());
    ctl.dispose();
    super.dispose();
  }

  void _restart({bool another = false}) {
    final old = ctl;
    setState(() {
      if (another) _round = (_round + 1) % a.rounds(ref.read(langProvider));
      _run++;
      ctl = _controller();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @visibleForTesting
  bool get watching => _watching;
  @visibleForTesting
  void nextRound() => _restart(another: true);

  Future<void> _listen() async {
    final p = ref.read(profileProvider), l = ref.read(langProvider), l2 = p?.secondLanguage;
    await _audio.speak('${a.title(l)}. ${a.say(l)}', l, key: a.id);
    if (mounted && l2 != null && l2 != l) await _audio.speak('${a.title(l2)}. ${a.say(l2)}', l2, key: a.id);
  }

  Future<void> _demo() async {
    if (_watching || ctl.demo == null) return;
    _demos++;
    setState(() => _watching = true);
    try {
      await ctl.demo!();
    } finally {
      if (mounted) setState(() => _watching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(langProvider), tr = ref.watch(trProvider), t = Theme.of(context).textTheme;
    final cfg = {...a.round(lang, _round), 'wordsLang': a.wordsLang(lang)}, tint = LrColors.area[a.area]!, size = MediaQuery.sizeOf(context);
    final l2 = ref.watch(profileProvider)?.secondLanguage, short = size.height < 480;
    final rounds = a.rounds(lang), hint = ctl.hint != null ? tr(ctl.hint!) : a.say(lang);
    final heading = Semantics(header: true, child: Text(l2 == null || l2 == lang ? a.title(lang) : '${a.title(lang)} · ${a.title(l2)}', maxLines: short ? 1 : 2, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: short ? 1.2 : 1.6), style: t.titleLarge));
    final body = IgnorePointer(ignoring: _watching, child: buildInteraction(a.type, cfg, ctl, key: ValueKey('$_round-$_run-$lang')));
    final finish = [
      _Next(icon: Icons.replay_rounded, label: tr('again'), onTap: _restart),
      if (rounds > 1) _Next(icon: Icons.arrow_forward_rounded, label: tr('another'), onTap: () => _restart(another: true)),
      if (ref.watch(contentProvider).guides.containsKey(a.extension)) _Next(icon: Icons.home_outlined, label: tr('try_real'), onTap: () => context.push('/guide/${a.extension}')),
      if (restDue(ref)) _Next(icon: Icons.spa_outlined, label: tr('peace'), onTap: () => context.go('/peace')),
    ];
    return Scaffold(
      backgroundColor: Color.lerp(LrColors.cream, tint, .14),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, short ? 6 : 14, 20, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (short)
                Row(children: [
                  Flexible(child: heading),
                  const SizedBox(width: 18),
                  Expanded(flex: 2, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: CaptionLine(rest: hint, maxLines: 1))),
                ])
              else
                heading,
              if (!short) MediaQuery.withClampedTextScaling(maxScaleFactor: 1.6, child: CaptionLine(rest: hint, maxLines: 2)),
              if (cfg['equation'] != null) Text(ctl.ready ? '${cfg['equation']}' : '${cfg['equation']}'.split(' = ').first, textAlign: TextAlign.center, style: t.headlineMedium),
            ]),
          ),
          Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: body)))),
          AnimatedSize(
            duration: motion(ref, context),
            alignment: Alignment.bottomCenter,
            child: ctl.ready && !_watching
                ? Container(
                    key: const ValueKey('finish'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final f in finish) Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: f)),
                    ]),
                  )
                : const SizedBox(width: double.infinity),
          ),
          WorkBar(onReturn: () => goBack(context), onListen: _listen, onWatch: _demo, watching: _watching),
        ]),
      ),
    );
  }
}

class _Next extends StatelessWidget {
  const _Next({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: KidButton(label: label, icon: icon, compact: true, onTap: onTap));
}

/// Picture that stands for an activity on its shelf.
Widget activityFace(ActivityDefinition a) => FaceView(Face(a.icon ?? (a.objects.isNotEmpty ? 'o:${a.objects.first}' : 'o:leaf')));
