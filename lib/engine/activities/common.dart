import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/state.dart';
import '../../core/theme/tokens.dart';
import '../activity_engine/controller.dart';

export 'package:flutter_riverpod/flutter_riverpod.dart' show ConsumerState, ConsumerWidget, ConsumerStatefulWidget, WidgetRef;

/// Base for interactions: shared configuration and short access to language, sound and motion.
abstract class ActivityBody extends ConsumerStatefulWidget {
  const ActivityBody({super.key, required this.config, required this.controller});
  final Map<String, dynamic> config;
  final ActivityController controller;
}

abstract class ActivityBodyState<T extends ActivityBody> extends ConsumerState<T> {
  Map<String, dynamic> get cfg => widget.config;
  ActivityController get ctl => widget.controller;
  String get lang => cfg['wordsLang'] as String? ?? ref.read(langProvider);
  String tr(String k) => ref.read(trProvider)(k);
  void sound(String n, {double gain = 1}) => ref.read(audioProvider).play(n, gain: gain);
  Future<void> say(String s, {String? l, String? key, bool slow = false}) => ref.read(audioProvider).speak(s, l ?? lang, key: key, slow: slow);
  bool get still => ref.read(accessProvider).still || MediaQuery.disableAnimationsOf(context);
  Duration ms(int n) => still ? Duration.zero : Duration(milliseconds: n);
  Future<void> demo();
  @override
  void initState() {
    super.initState();
    ctl.demo = demo;
  }
}

/// A large, quiet, focusable control for children: picture first, words second.
class KidButton extends StatelessWidget {
  const KidButton({super.key, required this.label, required this.onTap, this.icon, this.picture, this.selected = false, this.primary = false, this.compact = false, this.showLabel = true});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? picture;
  final bool selected, primary, compact, showLabel;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: primary ? Theme.of(context).colorScheme.primary : selected ? const Color(0xFFDDE6D3) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: selected ? LrColors.forest : Theme.of(context).colorScheme.outlineVariant, width: selected ? 3 : 1.2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Space.childTarget, minHeight: Space.childTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14, vertical: 6),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) Icon(icon, size: 30, color: fg),
                if (picture != null) SizedBox(width: 46, height: 46, child: picture),
                if (showLabel) ...[if (icon != null || picture != null) const SizedBox(width: 8), Flexible(child: Text(label, textAlign: TextAlign.center, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5), style: Theme.of(context).textTheme.titleMedium!.copyWith(color: fg, height: 1.15)))],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tap target that also takes keyboard and switch focus.
class FocusTap extends StatefulWidget {
  const FocusTap({super.key, required this.label, required this.onTap, required this.child, this.radius = 18, this.onDown = false, this.selected = false});
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final double radius;
  final bool onDown, selected;
  @override
  State<FocusTap> createState() => _FocusTapState();
}

class _FocusTapState extends State<FocusTap> {
  bool _f = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: FocusableActionDetector(
          onShowFocusHighlight: (v) => setState(() => _f = v),
          shortcuts: const {SingleActivator(LogicalKeyboardKey.space): ActivateIntent(), SingleActivator(LogicalKeyboardKey.enter): ActivateIntent()},
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
          child: Listener(
            onPointerDown: widget.onDown ? (_) => widget.onTap() : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onDown ? null : widget.onTap,
              child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.radius), border: _f || widget.selected ? Border.all(color: LrColors.forest, width: 3) : null), child: widget.child),
            ),
          ),
        ),
      );
}

double dist(Offset a, Offset b) => (a - b).distance;
double lerp(double a, double b, double t) => a + (b - a) * t;
const tau = math.pi * 2;
