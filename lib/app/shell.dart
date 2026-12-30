import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/tokens.dart';
import '../features/explore/voice_button.dart';
import '../shared/components/components.dart';
import 'state.dart';

/// The child's four places. A bar on phones, a side rail on wider screens.
class ChildShell extends ConsumerWidget {
  const ChildShell({super.key, required this.shell});
  final StatefulNavigationShell shell;
  static const _tabs = [('classroom', Icons.shelves), ('explore', Icons.explore_outlined), ('real_world', Icons.home_work_outlined), ('peace', Icons.spa_outlined)];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), wide = MediaQuery.sizeOf(context).width >= 700;
    Widget item(int i) {
      final on = shell.currentIndex == i;
      final (k, ic) = _tabs[i];
      return Semantics(
        button: true,
        selected: on,
        label: tr(k),
        excludeSemantics: true,
        onTap: () => shell.goBranch(i, initialLocation: on),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            ref.read(audioProvider).quiet();
            shell.goBranch(i, initialLocation: on);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 68, minWidth: 80),
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(color: on ? LrColors.sage.withValues(alpha: .5) : null, borderRadius: BorderRadius.circular(20)),
            child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(ic, size: 28, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: Text(tr(k), textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3), style: Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 14))),
            ]),
          ),
        ),
      );
    }

    final body = SafeArea(bottom: !wide, right: true, left: !wide, child: shell);
    return Scaffold(
      body: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(color: LrColors.linen, width: 124 + MediaQuery.paddingOf(context).left, child: SafeArea(right: false, child: Center(child: SingleChildScrollView(child: Column(children: [const SizedBox(height: 12), for (var i = 0; i < 4; i++) SizedBox(width: 116, child: item(i))]))))),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide ? null : Container(color: LrColors.linen, child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Row(children: [for (var i = 0; i < 4; i++) Expanded(child: item(i))])))),
    );
  }
}

/// Title row shared by the four places: who is here, what this place is, the voice button and the grown-ups' leaf.
class PlaceHeader extends ConsumerWidget {
  const PlaceHeader(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), p = ref.watch(profileProvider), many = (ref.watch(profilesProvider).value?.length ?? 0) > 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
      child: Row(children: [
        if (p != null)
          Semantics(
            button: many,
            label: many ? '${p.nickname}. ${tr('who')}' : p.nickname,
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: many ? () => context.go('/who') : null,
              child: Container(width: 64, height: 64, padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)), child: ObjectImage(p.avatar)),
            ),
          ),
        const SizedBox(width: 12),
        Expanded(child: Semantics(header: true, child: Text(tr(title), maxLines: 2, overflow: TextOverflow.ellipsis, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5), style: Theme.of(context).textTheme.headlineMedium))),
        const VoiceButton(),
        IconButton(
          tooltip: tr('grown_ups'),
          constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
          icon: const Icon(Icons.lock_person_outlined, color: LrColors.inkSoft, size: 24),
          onPressed: () => context.go('/gate'),
        ),
      ]),
    );
  }
}
