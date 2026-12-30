import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activities/common.dart';
import '../../engine/interaction_engine/face.dart';

/// The one bar every child screen ends with. Return, Listen and Watch never move.
class WorkBar extends ConsumerWidget {
  const WorkBar({super.key, required this.onReturn, required this.onListen, this.onWatch, this.watching = false, this.returnLabel = 'back_shelf'});
  final VoidCallback onReturn, onListen;
  final VoidCallback? onWatch;
  final bool watching;
  final String returnLabel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider), left = ref.watch(accessProvider).left;
    final items = [
      _BarButton(id: 'return', icon: Icons.shelves, label: tr(returnLabel), onTap: onReturn),
      const Spacer(),
      _BarButton(id: 'listen', icon: Icons.volume_up_outlined, label: tr('listen'), onTap: onListen),
      if (onWatch != null) ...[const SizedBox(width: 10), _BarButton(id: 'watch', icon: Icons.visibility_outlined, label: tr('watch'), onTap: watching ? null : onWatch, on: watching)],
    ];
    return Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 8), child: Row(children: left ? items.reversed.toList() : items));
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.id, required this.icon, required this.label, required this.onTap, this.on = false});
  final String id, label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool on;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          key: ValueKey('bar-$id'),
          color: on ? const Color(0xFFDDE6D3) : LrColors.linen,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 76, minHeight: Space.childTarget, maxWidth: 116),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(label, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4), style: Theme.of(context).textTheme.labelLarge)),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// What is being said, in writing. Appears only while someone is speaking.
class CaptionLine extends ConsumerWidget {
  const CaptionLine({super.key, this.rest = '', this.style, this.maxLines = 3});
  final String rest;
  final TextStyle? style;
  final int maxLines;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ValueListenableBuilder(
        valueListenable: ref.watch(audioProvider).caption,
        builder: (_, c, _) => Semantics(liveRegion: true, child: Text(c ?? rest, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style ?? Theme.of(context).textTheme.bodyLarge)),
      );
}

/// A wooden tray holding one piece of work.
class TrayCard extends StatelessWidget {
  const TrayCard({super.key, required this.label, required this.face, required this.onTap, this.tint, this.note});
  final String label;
  final String? note;
  final Widget face;
  final VoidCallback onTap;
  final Color? tint;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return FocusTap(
      label: note == null ? label : '$label. $note',
      radius: 24,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: Color.lerp(Colors.white, tint ?? LrColors.sage, .22), borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        child: Column(children: [
          Expanded(
            child: Stack(alignment: Alignment.bottomCenter, children: [
              Positioned(left: 6, right: 6, bottom: 0, height: 22, child: DecoratedBox(decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [LrColors.woodLight, LrColors.wood]), borderRadius: BorderRadius.circular(9)))),
              Padding(padding: const EdgeInsets.only(bottom: 11), child: face),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6).scale(16) * 2.6,
            child: Center(child: Text(label, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleMedium!.copyWith(fontSize: 16, height: 1.2))),
          ),
        ]),
      ),
    );
  }
}

/// Grid of trays that keeps a comfortable size on every screen.
class TrayGrid extends StatelessWidget {
  const TrayGrid({super.key, required this.children, this.extent = 190});
  final List<Widget> children;
  final double extent;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6).scale(16) / 16;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: extent, mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: 156 + 42 * scale),
        delegate: SliverChildListDelegate(children),
      ),
    );
  }
}

/// Heading for child pages below the four main ones.
class ChildPage extends ConsumerWidget {
  const ChildPage({super.key, required this.title, required this.slivers, this.say, this.tint, this.back});
  final String title;
  final String? say;
  final List<Widget> slivers;
  final Color? tint;
  final VoidCallback? back;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        backgroundColor: tint == null ? null : Color.lerp(LrColors.cream, tint, .16),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.headlineMedium)))),
                ...slivers,
              ]),
            ),
            WorkBar(returnLabel: 'back', onReturn: back ?? () => goBack(context), onListen: () => ref.read(audioProvider).speak(say ?? title, ref.read(langProvider))),
          ]),
        ),
      );
}

void goBack(BuildContext context, [String fallback = '/classroom']) => context.canPop() ? context.pop() : context.go(fallback);

class ObjectImage extends StatelessWidget {
  const ObjectImage(this.name, {super.key, this.size});
  final String name;
  final double? size;
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: FaceView(Face('o:$name')));
}

/// Readable width on tablets.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child, this.width = 640});
  final Widget child;
  final double width;
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}

/// Empty and error states share one calm shape.
class QuietState extends StatelessWidget {
  const QuietState({super.key, required this.picture, required this.text, this.action, this.onAction});
  final String picture, text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ObjectImage(picture, size: 130),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (action != null) Padding(padding: const EdgeInsets.only(top: 20), child: FilledButton(onPressed: onAction, child: Text(action!))),
          ]),
        ),
      );
}
