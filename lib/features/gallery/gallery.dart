import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/database/database.dart';
import '../../core/theme/tokens.dart';
import '../../shared/components/components.dart';

/// The child's own pictures. Looking only: removing one is a grown-up's job.
class GalleryPage extends ConsumerWidget {
  const GalleryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), all = ref.watch(creationsProvider);
    return ChildPage(title: tr('my_work'), tint: LrColors.terracotta, slivers: [
      if (all.value?.isEmpty ?? true)
        SliverFillRemaining(hasScrollBody: false, child: all.isLoading ? const SizedBox.shrink() : QuietState(picture: 'pencil', text: tr('no_pictures'), action: tr('start'), onAction: () => context.push('/activity/art_music.free_drawing')))
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 260, mainAxisSpacing: 14, crossAxisSpacing: 14),
            itemCount: all.value!.length,
            itemBuilder: (_, i) => _Picture(all.value![i], '${tr('my_work')} ${i + 1}'),
          ),
        ),
    ]);
  }
}

class _Picture extends StatelessWidget {
  const _Picture(this.c, this.label);
  final SavedCreation c;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        image: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (c2) => Scaffold(
                    body: SafeArea(
                        child: Column(children: [
                      Expanded(child: InteractiveViewer(child: Center(child: Image.memory(c.png, semanticLabel: label)))),
                      Consumer(builder: (c3, ref, _) => WorkBar(returnLabel: 'back', onReturn: () => Navigator.of(c2).pop(), onListen: () => ref.read(audioProvider).speak(label, ref.read(langProvider)))),
                    ])),
                  ))),
          child: Container(decoration: BoxDecoration(color: Colors.white, border: Border.all(color: LrColors.wood, width: 6), borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.all(8), child: Image.memory(c.png, fit: BoxFit.contain, cacheWidth: 500)),
        ),
      );
}
