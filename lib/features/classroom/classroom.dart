import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activities/common.dart';
import '../../engine/activity_engine/activity_screen.dart';
import '../../engine/activity_engine/definition.dart';
import '../../engine/interaction_engine/face.dart';
import '../../shared/components/components.dart';

/// Eight open shelves. Each shows real pieces of its own work, so a child who cannot read can still choose.
class ClassroomPage extends ConsumerWidget {
  const ClassroomPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(children: [
        const PlaceHeader('classroom'),
        Expanded(
          child: LayoutBuilder(builder: (_, b) {
            final cols = b.maxWidth > 1050 ? 3 : b.maxWidth > 620 ? 2 : 1;
            final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6).scale(18) / 18;
            return GridView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 16, crossAxisSpacing: 16, mainAxisExtent: 146 + 34 * scale),
              children: [for (final a in areas) ShelfUnit(area: a)],
            );
          }),
        ),
      ]);
}

/// Things that show best what a shelf holds.
const _onShelf = {
  'practical_life': ['o:jug', 'o:spoon', 'o:broom', 'o:cup'],
  'sensorial': ['s:triangle:2B5EA6', 'o:sphere', 'o:cylinder', 'o:cone'],
  'language': ['o:books', 'o:pencil', 't:a', 'o:cat'],
  'mathematics': ['b:10', 'b:100', 'rod:4', 'o:cube'],
  'geography': ['o:globe', 'o:mountain', 'o:island', 'o:river'],
  'science': ['o:seedling', 'o:butterfly', 'o:snail', 'o:leaves'],
  'art_music': ['o:bell', 'o:longdrum', 'o:flute', 'o:guitar'],
  'grace_courtesy': ['o:gift', 'o:hand', 'o:chair', 'o:teddy'],
};

class ShelfUnit extends ConsumerWidget {
  const ShelfUnit({super.key, required this.area});
  final String area;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), tint = LrColors.area[area]!, t = Theme.of(context).textTheme;
    return FocusTap(
      label: tr(area),
      radius: 20,
      onTap: () => context.push('/shelf/$area'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: Color.lerp(Colors.white, tint, .42)!,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  for (final f in _onShelf[area]!) Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 92, maxHeight: 92), child: FaceView(Face(f), content: ref.watch(contentProvider)))),
                ]),
              ),
            ),
            Container(height: 12, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [LrColors.woodLight, LrColors.wood]))),
            Container(
              color: LrColors.woodDark.withValues(alpha: .18),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              child: Text(tr(area), maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6), style: t.titleMedium),
            ),
          ]),
        ),
      ),
    );
  }
}

class ShelfPage extends ConsumerWidget {
  const ShelfPage({super.key, required this.area});
  final String area;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), lang = ref.watch(langProvider), list = ref.watch(shelfProvider(area)), tint = LrColors.area[area] ?? LrColors.sage;
    return ChildPage(
      title: tr(area),
      say: '${tr(area)}. ${tr('t2')}',
      tint: tint,
      slivers: [
        if (list.isEmpty)
          SliverFillRemaining(child: QuietState(picture: 'basket', text: tr('nothing_yet')))
        else
          TrayGrid(children: [for (final a in list) TrayCard(label: a.title(lang), face: activityFace(a), tint: tint, onTap: () => context.push('/activity/${a.id}'))]),
      ],
    );
  }
}
