import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/activity_engine/activity_screen.dart';
import '../features/classroom/classroom.dart';
import '../features/explore/explore.dart';
import '../features/gallery/gallery.dart';
import '../features/onboarding/onboarding.dart';
import '../features/parent/parent.dart';
import '../features/peace_corner/peace.dart';
import '../features/real_world/real_world.dart';
import '../features/stories/stories.dart';
import '../shared/components/components.dart';
import 'shell.dart';
import 'state.dart';

GoRouter buildRouter(WidgetRef ref, {String initial = '/'}) {
  final gate = ValueNotifier(0);
  ref.listenManual(gateProvider, (_, _) => gate.value++);
  Page<void> page(GoRouterState s, Widget child) => CustomTransitionPage(
        key: s.pageKey,
        child: child,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (c, a, _, w) => MediaQuery.disableAnimationsOf(c) ? w : FadeTransition(opacity: CurveTween(curve: Curves.easeOut).animate(a), child: w),
      );
  GoRoute r(String path, Widget Function(GoRouterState) b) => GoRoute(path: path, pageBuilder: (_, s) => page(s, b(s)));
  StatefulShellBranch tab(String path, Widget w) => StatefulShellBranch(routes: [GoRoute(path: path, builder: (_, _) => w)]);

  return GoRouter(
    initialLocation: initial,
    refreshListenable: gate,
    redirect: (_, s) {
      final p = s.matchedLocation;
      if ((p == '/parent' || p.startsWith('/parent/')) && !ref.read(gateProvider)) return '/gate';
      return null;
    },
    errorBuilder: (c, _) => Scaffold(body: SafeArea(child: QuietState(picture: 'leaf', text: ref.read(trProvider)('classroom'), action: ref.read(trProvider)('back'), onAction: () => c.go('/classroom')))),
    routes: [
      r('/', (_) => const StartPage()),
      r('/welcome', (_) => const ParentOnboarding()),
      r('/changes', (_) => const DocumentsChanged()),
      r('/tour', (_) => const ChildTour()),
      r('/who', (_) => const WhoPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => ChildShell(shell: shell),
        branches: [tab('/classroom', const ClassroomPage()), tab('/explore', const ExplorePage()), tab('/real', const RealWorldPage()), tab('/peace', const PeacePage())],
      ),
      r('/shelf/:area', (s) => ShelfPage(key: ValueKey(s.uri.path), area: s.pathParameters['area']!)),
      r('/activity/:id', (s) {
        final a = ref.read(contentProvider).activity(s.pathParameters['id']!);
        return a == null ? Scaffold(body: SafeArea(child: Builder(builder: (c) => QuietState(picture: 'basket', text: ref.read(trProvider)('nothing_yet'), action: ref.read(trProvider)('back'), onAction: () => goBack(c))))) : ActivityScreen(key: ValueKey(a.id), activity: a);
      }),
      r('/guide/:id', (s) => GuidePage(key: ValueKey(s.uri.path), id: s.pathParameters['id']!)),
      r('/peace/:kind', (s) => PeaceRoom(key: ValueKey(s.uri.path), kind: s.pathParameters['kind']!)),
      r('/stories', (_) => const StoriesPage()),
      r('/story/:id', (s) => StoryReader(key: ValueKey(s.uri.path), id: s.pathParameters['id']!)),
      r('/gallery', (_) => const GalleryPage()),
      r('/gate', (_) => const GatePage()),
      ShellRoute(
        pageBuilder: (_, s, child) => page(s, ParentScope(child: child)),
        routes: [r('/parent', (_) => const ParentHome()), for (final e in parentPages.entries) r('/parent/${e.key}', (_) => e.value())],
      ),
    ],
  );
}
