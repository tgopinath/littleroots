import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activity_engine/activity_screen.dart';
import '../../shared/components/components.dart';

/// A few things the child might like, stories, and their own pictures.
class ExplorePage extends ConsumerWidget {
  const ExplorePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), lang = ref.watch(langProvider), c = ref.watch(contentProvider), p = ref.watch(profileProvider);
    final sessions = ref.watch(sessionsProvider).value ?? const [];
    // With suggestions off, the same place simply shows one thing from every shelf.
    final picks = recommend(c, p?.recommendations ?? true ? sessions : const [], ageGroup: p?.ageGroup ?? '3-4', lang: lang, full: ref.watch(fullLibraryProvider));
    return Column(children: [
      const PlaceHeader('explore'),
      Expanded(
        child: CustomScrollView(slivers: [
          TrayGrid(extent: 260, children: [
            TrayCard(label: tr('stories'), face: const ObjectImage('books'), tint: LrColors.lavender, onTap: () => context.push('/stories')),
            TrayCard(label: tr('my_work'), face: const ObjectImage('pencil'), tint: LrColors.terracotta, onTap: () => context.push('/gallery')),
          ]),
          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 4), child: Text(tr('suggestions'), style: Theme.of(context).textTheme.titleLarge))),
          TrayGrid(children: [for (final r in picks) TrayCard(label: r.activity.title(lang), face: activityFace(r.activity), tint: LrColors.area[r.activity.area], onTap: () => context.push('/activity/${r.activity.id}'))]),
        ]),
      ),
    ]);
  }
}
