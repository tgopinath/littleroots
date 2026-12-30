import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/audio/audio.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activities/common.dart';
import '../../engine/activity_engine/definition.dart';
import '../../shared/components/components.dart';

class StoriesPage extends ConsumerWidget {
  const StoriesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(langProvider);
    return ChildPage(title: ref.watch(trProvider)('stories'), tint: LrColors.lavender, slivers: [
      TrayGrid(extent: 240, children: [for (final s in ref.watch(contentProvider).stories) TrayCard(label: s.title(lang), face: ObjectImage(s.pages.first.object), tint: LrColors.lavender, onTap: () => context.push('/story/${s.id}'))]),
    ]);
  }
}

/// One picture and one or two sentences on a page. Pages turn only when the child turns them.
class StoryReader extends ConsumerStatefulWidget {
  const StoryReader({super.key, required this.id});
  final String id;
  @override
  ConsumerState<StoryReader> createState() => _StoryReaderState();
}

class _StoryReaderState extends ConsumerState<StoryReader> {
  int _i = 0;
  late final AudioService _audio;
  Story? get story => ref.read(contentProvider).stories.where((s) => s.id == widget.id).firstOrNull;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioProvider);
    final p = ref.read(profileProvider), s = story;
    if (p != null && s != null) {
      ref.read(dbProvider).storyPage(p.id, s.id).then((v) => mounted && _i == 0 && v < s.pages.length - 1 ? setState(() => _i = v) : null);
    }
  }

  @override
  void dispose() {
    _audio.quiet();
    super.dispose();
  }

  void _go(int i) {
    _audio.stopSpeaking();
    _audio.play('paper', gain: .5);
    setState(() => _i = i);
    final p = ref.read(profileProvider);
    if (p != null) ref.read(dbProvider).setStoryPage(p.id, widget.id, i);
  }

  @override
  Widget build(BuildContext context) {
    final s = story, tr = ref.watch(trProvider), lang = ref.watch(langProvider), t = Theme.of(context).textTheme;
    if (s == null) return ChildPage(title: tr('stories'), slivers: [SliverFillRemaining(child: QuietState(picture: 'books', text: tr('nothing_yet')))]);
    final p = s.pages[_i], wide = MediaQuery.sizeOf(context).aspectRatio > 1.1;
    final pic = AnimatedSwitcher(duration: motion(ref, context, 320), child: ObjectImage(p.object, key: ValueKey(_i)));
    final words = Semantics(liveRegion: true, child: Text(p.text(lang), textAlign: TextAlign.center, style: t.headlineMedium!.copyWith(fontWeight: FontWeight.w400, height: 1.45)));
    final turn = Row(children: [
      KidButton(label: tr('back'), icon: Icons.chevron_left_rounded, showLabel: false, onTap: _i == 0 ? null : () => _go(_i - 1)),
      Expanded(child: Text('${_i + 1} / ${s.pages.length}', textAlign: TextAlign.center, style: t.bodyLarge)),
      KidButton(label: tr(_i == s.pages.length - 1 ? 'again' : 'next'), icon: _i == s.pages.length - 1 ? Icons.replay_rounded : Icons.chevron_right_rounded, showLabel: false, onTap: () => _go((_i + 1) % s.pages.length)),
    ]);
    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -200 && _i < s.pages.length - 1) _go(_i + 1);
            if (v > 200 && _i > 0) _go(_i - 1);
          },
          behavior: HitTestBehavior.opaque,
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: Text(s.title(lang), style: t.titleMedium)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: wide
                    ? Row(children: [Expanded(child: pic), const SizedBox(width: 24), Expanded(child: Center(child: SingleChildScrollView(child: words)))])
                    : Column(children: [Expanded(flex: 3, child: pic), const SizedBox(height: 16), Expanded(flex: 2, child: SingleChildScrollView(child: words))]),
              ),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Narrow(child: turn)),
            WorkBar(returnLabel: 'back', onReturn: () => goBack(context), onListen: () => _audio.speak(p.text(lang), lang, key: 'story.${s.id}.$_i')),
          ]),
        ),
      ),
    );
  }
}
