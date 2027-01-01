import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/lang/words.dart';
import '../../app/shell.dart';
import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activity_engine/definition.dart';
import '../../shared/components/components.dart';

const realWorldCategories = [('home', 'house'), ('kitchen', 'bowl'), ('gardening', 'wateringcan'), ('nature', 'leaves'), ('outdoor', 'tree'), ('art', 'scissors'), ('practical_maths', 'coin'), ('language', 'books'), ('family', 'gift'), ('sensory', 'feather')];

/// Children choose by picture; the page itself is for the grown-up and child together.
class RealWorldPage extends ConsumerStatefulWidget {
  const RealWorldPage({super.key});
  @override
  ConsumerState<RealWorldPage> createState() => _RealWorldPageState();
}

class _RealWorldPageState extends ConsumerState<RealWorldPage> {
  String cat = 'home';
  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider), lang = ref.watch(langProvider), t = Theme.of(context).textTheme;
    final list = ref.watch(contentProvider).guides.values.where((g) => g.category == cat).toList();
    return Column(children: [
      const PlaceHeader('real_world'),
      SizedBox(
        height: 74 + MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4).scale(22),
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final (id, pic) in realWorldCategories)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                button: true,
                selected: cat == id,
                label: tr('c_$id'),
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => cat = id),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 84),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: cat == id ? LrColors.sage.withValues(alpha: .45) : null),
                    child: Column(children: [ObjectImage(pic, size: 48), const Spacer(), Text(tr('c_$id'), textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4), style: t.labelLarge!.copyWith(fontSize: 14, height: 1.2))]),
                  ),
                ),
              ),
            ),
        ]),
      ),
      Expanded(
        child: ListView.separated(
          key: PageStorageKey(cat),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => Narrow(child: _GuideTile(list[i], lang)),
        ),
      ),
    ]);
  }
}

class _GuideTile extends ConsumerWidget {
  const _GuideTile(this.g, this.lang);
  final RealWorldGuide g;
  final String lang;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          minTileHeight: 72,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          title: Text(g.title(lang), style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text('${g.ages} · ${ref.watch(trProvider)('sup_${g.supervision}')}'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push('/guide/${g.id}'),
        ),
      );
}

class GuidePage extends ConsumerWidget {
  const GuidePage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), lang = ref.watch(langProvider), g = ref.watch(contentProvider).guides[id], t = Theme.of(context).textTheme;
    if (g == null) return ChildPage(title: tr('real_world'), slivers: [SliverFillRemaining(child: QuietState(picture: 'leaf', text: tr('nothing_yet')))]);
    final next = ref.watch(contentProvider).guides[g.followUp];
    Widget part(String k, String body, {IconData? icon}) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [if (icon != null) ...[Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 8)], Expanded(child: Semantics(header: true, child: Text(tr(k), style: t.titleMedium)))]),
            const SizedBox(height: 4),
            Text(body, style: t.bodyLarge),
          ]),
        );
    final pic = realWorldCategories.where((c) => c.$1 == g.category).firstOrNull?.$2 ?? 'leaf';
    return ChildPage(
      title: g.title(lang),
      tint: LrColors.sage,
      slivers: [
        SliverToBoxAdapter(
          child: Narrow(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [ObjectImage(pic, size: 84), const SizedBox(width: 14), Expanded(child: Text('${g.ages}\n${tr('sup_${g.supervision}')}', style: t.titleMedium))]),
                const SizedBox(height: 18),
                Semantics(header: true, child: Text(tr('g_need'), style: t.titleMedium)),
                for (final m in g.materials) Padding(padding: const EdgeInsets.only(top: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('•  '), Expanded(child: Text(m, style: t.bodyLarge))])),
                const SizedBox(height: 20),
                part('g_prepare', g.prepare),
                part('g_show', g.demonstrate),
                part('g_explore', g.explore),
                Container(padding: const EdgeInsets.fromLTRB(16, 14, 16, 0), margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: const Color(0xFFFBEBDD), borderRadius: BorderRadius.circular(18)), child: part('g_safety', g.safety, icon: Icons.shield_outlined)),
                if (next != null && next.id != g.id) OutlinedButton(onPressed: () => context.pushReplacement('/guide/${next.id}'), child: Text('${tr('g_next')}: ${next.title(lang)}')),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}
