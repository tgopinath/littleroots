import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/lang/words.dart';import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/audio/audio.dart';
import '../../app/state.dart';
import '../../core/database/database.dart';
import '../../core/privacy/documents.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activity_engine/content.dart';
import '../../engine/activity_engine/definition.dart';
import '../../shared/components/components.dart';
import '../explore/voice_button.dart';
import '../onboarding/onboarding.dart';
import '../real_world/real_world.dart';
import 'purchases.dart';

/// Starts the app afresh after everything is deleted. Set by the boot widget.
final restartProvider = Provider<VoidCallback>((_) => () {});

final parentPages = <String, Widget Function()>{
  'profiles': () => const ProfilesPage(),
  'history': () => const HistoryPage(),
  'notes': () => const NotesPage(),
  'pictures': () => const PicturesPage(),
  'guide': () => const ParentGuidePage(),
  'print': () => const PrintPage(),
  'language': () => const LanguagePage(),
  'sound': () => const SoundPage(),
  'access': () => const AccessPage(),
  'session': () => const SessionPage(),
  'content': () => const ContentPage(),
  'library': () => const LibraryPage(),
  'privacy': () => const PrivacyPage(),
  'help': () => const HelpPage(),
  'policy': () => const _DocPage(privacyPolicy),
  'terms': () => const _DocPage(terms),
};

/// A question a young child cannot answer. It deters; it is not proof of age or consent.
class GatePage extends ConsumerStatefulWidget {
  const GatePage({super.key, this.random});
  final Random? random;
  @override
  ConsumerState<GatePage> createState() => _GatePageState();
}

class _GatePageState extends ConsumerState<GatePage> {
  static const _words = ['', '', '', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
  late final _r = widget.random ?? Random();
  late int a = 3 + _r.nextInt(7), b = 3 + _r.nextInt(7);
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _check() {
    if (int.tryParse(_c.text) == a * b) {
      ref.read(gateProvider.notifier).open();
      return context.go('/parent');
    }
    setState(() {
      a = 3 + _r.nextInt(7);
      b = 3 + _r.nextInt(7);
      _c.clear();
      _error = 'That is not it. Here is another one.';
    });
  }

  @override
  Widget build(BuildContext context) => _BackTo(
        '/classroom',
        child: Scaffold(
          appBar: AppBar(leading: BackButton(onPressed: () => context.go('/classroom')), title: Text(ref.watch(trProvider)('grown_ups'))),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Narrow(
                width: 420,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('For grown-ups', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text('Please answer in numbers: ${_words[a]} times ${_words[b]}.', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 20),
                  TextField(controller: _c, autofocus: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)], decoration: InputDecoration(labelText: Words.tr('Answer'), errorText: _error == null ? null : Words.tr(_error!)), onSubmitted: (_) => _check()),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _check, child: const Text('Open')),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Everything inside is for grown-ups. Leaving it closes the gate.
class ParentScope extends ConsumerStatefulWidget {
  const ParentScope({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ParentScope> createState() => _ParentScopeState();
}

class _ParentScopeState extends ConsumerState<ParentScope> {
  late final Gate _gate = ref.read(gateProvider.notifier);
  @override
  void initState() {
    super.initState();
    _gate;
  }

  @override
  void dispose() {
    Future.microtask(() {
      try {
        _gate.close();
      } catch (_) {} // the whole app was restarted
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _BackTo extends StatelessWidget {
  const _BackTo(this.to, {required this.child});
  final String to;
  final Widget child;
  @override
  Widget build(BuildContext context) => PopScope(canPop: false, onPopInvokedWithResult: (did, _) => did ? null : context.go(to), child: child);
}

class ParentPage extends StatelessWidget {
  const ParentPage({super.key, required this.title, required this.children, this.action});
  final String title;
  final List<Widget> children;
  final Widget? action;
  @override
  Widget build(BuildContext context) => _BackTo(
        '/parent',
        child: Scaffold(
          appBar: AppBar(leading: BackButton(onPressed: () => context.go('/parent')), title: Text(title)),
          floatingActionButton: action,
          body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 96), children: [Narrow(width: 720, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))])),
        ),
      );
}

Widget _p(BuildContext c, String s) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(s, style: Theme.of(c).textTheme.bodyMedium));
Widget _h(BuildContext c, String s) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Semantics(header: true, child: Text(s, style: Theme.of(c).textTheme.titleMedium)));

Future<bool> _confirm(BuildContext c, String title, String body, String yes) async =>
    await showDialog<bool>(
        context: c,
        builder: (d) => AlertDialog(title: Text(title), content: Text(body), actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: Theme.of(d).colorScheme.error), onPressed: () => Navigator.pop(d, true), child: Text(yes)),
            ])) ??
    false;

void _note(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(s)));

String _day(DateTime d) {
  final l = d.toLocal(), n = DateTime.now(), diff = DateTime(n.year, n.month, n.day).difference(DateTime(l.year, l.month, l.day)).inDays;
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return diff == 0 ? 'Today' : diff == 1 ? 'Yesterday' : '${l.day} ${m[l.month - 1]}${l.year == n.year ? '' : ' ${l.year}'}';
}

class ParentHome extends ConsumerWidget {
  const ParentHome({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme, c = ref.watch(contentProvider), p = ref.watch(profileProvider), tr = ref.watch(trProvider), lang = ref.watch(langProvider);
    final all = ref.watch(sessionsProvider).value ?? const <ActivitySession>[];
    final week = all.where((s) => DateTime.now().toUtc().difference(s.startedAt).inDays < 7).toList();
    final byArea = <String, int>{}, times = <String, int>{};
    for (final s in week) {
      final a = c.activity(s.activityId);
      if (a == null) continue;
      byArea[a.area] = (byArea[a.area] ?? 0) + 1;
      times[a.id] = (times[a.id] ?? 0) + 1;
    }
    final most = times.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final shelves = byArea.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final picks = p == null || !p.recommendations ? const <({ActivityDefinition activity, String why})>[] : recommend(c, all, ageGroup: p.ageGroup, lang: lang, full: ref.watch(fullLibraryProvider), count: 3);
    Widget link(IconData i, String title, String sub, String to) => ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 16), leading: Icon(i, color: Theme.of(context).colorScheme.primary), title: Text(title), subtitle: Text(sub), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => context.go('/parent/$to'));
    Widget group(String h, List<Widget> l) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_h(context, h), Card(clipBehavior: Clip.antiAlias, child: Column(children: l)), const SizedBox(height: 8)]);
    final overview = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p != null)
        Row(children: [
          Container(width: 64, height: 64, padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: ObjectImage(p.avatar)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [TypedText(p.nickname, style: t.titleLarge), Text('${p.ageGroup.replaceAll('-', ' to ')} years · ${languages[p.language]}', style: t.bodySmall)])),
        ]),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('The last seven days', style: t.titleMedium),
            const SizedBox(height: 8),
            if (week.isEmpty)
              Text('Nothing yet. What your child chooses will appear here as a plain record, without marks or scores.', style: t.bodyMedium)
            else ...[
              Text('Chose: ${most.take(3).map((e) => '${c.activity(e.key)!.title(lang)}${e.value > 1 ? ' (${e.value} times)' : ''}').join(', ')}', style: t.bodyMedium),
              const SizedBox(height: 6),
              Text('Shelves visited: ${shelves.map((e) => tr(e.key)).join(', ')}', style: t.bodyMedium),
              if (most.first.value >= 3) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Repeating is often how a child masters something. There is no need to move on from ${c.activity(most.first.key)!.title(lang)}.', style: t.bodySmall)),
            ],
          ]),
        ),
      ),
      if (picks.isNotEmpty) ...[
        _h(context, 'You could offer'),
        Card(
          child: Column(children: [
            for (final r in picks) ListTile(leading: const Icon(Icons.eco_outlined, color: LrColors.forest), title: Text(r.activity.title(lang)), subtitle: Text('${r.why}. ${c.guides[r.activity.extension] == null ? '' : 'At home: ${c.guides[r.activity.extension]!.title(lang)}'}')),
          ]),
        ),
      ],
      const SizedBox(height: 8),
    ]);
    final links = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      group('Your child', [
        link(Icons.child_care_outlined, 'Profiles', 'Add, edit or remove', 'profiles'),
        link(Icons.history_rounded, 'What was used', 'A plain record of work', 'history'),
        link(Icons.edit_note_rounded, 'Observations', 'Your private notes', 'notes'),
        link(Icons.image_outlined, 'Saved pictures', 'Share or remove', 'pictures'),
      ]),
      group('For you', [
        link(Icons.menu_book_outlined, 'Parent guide', 'Short reads for daily life', 'guide'),
        link(Icons.print_outlined, 'Ideas to print or save', '${c.guides.length} real-world activities', 'print'),
      ]),
      group('Settings', [
        link(Icons.translate_rounded, 'Language', languages[ref.watch(langProvider)]!, 'language'),
        link(Icons.volume_up_outlined, 'Voice and sound', 'Volumes, speech and microphone', 'sound'),
        link(Icons.accessibility_new_rounded, 'Comfort and access', 'Contrast, movement, left hand', 'access'),
        link(Icons.hourglass_empty_rounded, 'Time and suggestions', 'Gentle reminder, suggestions', 'session'),
        link(Icons.inventory_2_outlined, 'Content on this device', '${c.activities.length} activities, all offline', 'content'),
        link(Icons.local_library_outlined, 'Full library', kFullLibraryOpen ? 'Everything is open' : 'Plans and restore', 'library'),
      ]),
      group('Privacy and help', [
        link(Icons.shield_outlined, 'Privacy', 'Export or delete', 'privacy'),
        link(Icons.help_outline_rounded, 'Help', 'Common questions', 'help'),
        link(Icons.description_outlined, 'Privacy policy', 'Version ${privacyPolicy.version}', 'policy'),
        link(Icons.gavel_rounded, 'Terms of use', 'Version ${terms.version}', 'terms'),
      ]),
    ]);
    return _BackTo(
      '/classroom',
      child: Scaffold(
        appBar: AppBar(leading: IconButton(tooltip: tr('classroom'), icon: const Icon(Icons.close_rounded), onPressed: () => context.go('/classroom')), title: Text(tr('grown_ups'))),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (_, b) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
              child: b.maxWidth > 860
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: overview), const SizedBox(width: 28), Expanded(child: links)])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [overview, links]),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfilesPage extends ConsumerWidget {
  const ProfilesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(profilesProvider).value ?? const [], now = ref.watch(profileProvider);
    return ParentPage(
      title: 'Profiles',
      action: FloatingActionButton.extended(onPressed: () => _edit(context, null), icon: const Icon(Icons.add_rounded), label: const Text('Add a child')),
      children: [
        _p(context, 'Each child has their own shelf history, pictures and comfort settings. Records are never compared.'),
        for (final p in all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                minTileHeight: 76,
                leading: ObjectImage(p.avatar, size: 48),
                title: TypedText(p.nickname),
                subtitle: Text('${p.ageGroup.replaceAll('-', ' to ')} years${p.id == now?.id ? ' · here now' : ''}'),
                onTap: () => ref.read(prefsProvider.notifier).set('profile', p.id),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: Words.tr('Edit ${p.nickname}'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, p)),
                  IconButton(
                      tooltip: Words.tr('Remove ${p.nickname}'),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (!await _confirm(context, 'Remove ${p.nickname}?', 'Their record, notes and pictures will be deleted from this device. This cannot be undone.', 'Remove')) return;
                        await ref.read(dbProvider).deleteProfile(p.id);
                        if (context.mounted && all.length == 1) context.go('/welcome');
                      }),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  void _edit(BuildContext context, ChildProfile? p) => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, useSafeArea: true, builder: (_) => ProfileForm(profile: p));
}

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({super.key, this.profile});
  final ChildProfile? profile;
  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  late final _name = TextEditingController(text: widget.profile?.nickname);
  late String _avatar = widget.profile?.avatar ?? 'owl', _age = widget.profile?.ageGroup ?? '3-4', _lang = widget.profile?.language ?? ref.read(langProvider);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final n = _name.text.trim(), db = ref.read(dbProvider), p = widget.profile;
    if (n.isEmpty) return;
    p == null ? await db.addProfile(nickname: n, avatar: _avatar, ageGroup: _age, language: _lang) : await db.updateProfile(p.copyWith(nickname: n, avatar: _avatar, ageGroup: _age, language: _lang));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _name, maxLength: 24, textCapitalization: TextCapitalization.words, autocorrect: false, decoration: InputDecoration(labelText: Words.tr('A name to call them')), onChanged: (_) => setState(() {})),
          _h(context, 'Picture'),
          AvatarPicker(value: _avatar, onChanged: (v) => setState(() => _avatar = v)),
          _h(context, 'Age'),
          AgePicker(value: _age, onChanged: (v) => setState(() => _age = v)),
          _h(context, 'Language'),
          LanguagePicker(value: _lang, onChanged: (v) => setState(() => _lang = v)),
          const SizedBox(height: 20),
          FilledButton(onPressed: _name.text.trim().isEmpty ? null : _save, child: const Text('Save')),
        ]),
      );
}

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(contentProvider), all = ref.watch(sessionsProvider).value ?? const [], p = ref.watch(profileProvider), lang = ref.watch(langProvider);
    String? last;
    return ParentPage(title: 'What was used', children: [
      _p(context, 'What was chosen and for how long. The app does not record mistakes or give marks.'),
      if (all.isEmpty) const Padding(padding: EdgeInsets.only(top: 40), child: QuietState(picture: 'basket', text: 'Nothing has been used yet.')),
      for (final s in all) ...[
        if (_day(s.startedAt) != last) _h(context, last = _day(s.startedAt)),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.activity(s.activityId)?.title(lang) ?? s.activityId),
          subtitle: Text([
            s.seconds < 60 ? 'Under a minute' : '${(s.seconds / 60).round()} min',
            if (s.repeats > 0) 'repeated ${s.repeats} ${s.repeats == 1 ? 'time' : 'times'}',
            if (s.demos > 0) 'watched the demonstration',
            if (s.finished) 'arranged to completion',
          ].join(' · ')),
        ),
      ],
      if (all.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: OutlinedButton(
              onPressed: () async {
                if (await _confirm(context, 'Clear this record?', 'Suggestions will start again too. Notes and pictures stay.', 'Clear')) await ref.read(dbProvider).clearHistory(p!.id);
              },
              child: const Text('Clear the record and suggestions')),
        ),
    ]);
  }
}

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});
  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _c = TextEditingController();
  static const _starters = ['Chose by themselves: ', 'Repeated: ', 'Asked for help with: ', 'Did without help: ', 'Enjoyed: '];
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesProvider).value ?? const [], p = ref.watch(profileProvider);
    return ParentPage(title: 'Observations', children: [
      _p(context, 'Write what you saw, not what you think it means. Notes stay on this device.'),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final s in _starters)
          ActionChip(label: Text(s.replaceAll(': ', '')), onPressed: () => setState(() {
                _c.text = '${_c.text}${_c.text.isEmpty ? '' : '\n'}$s';
                _c.selection = TextSelection.collapsed(offset: _c.text.length);
              })),
      ]),
      const SizedBox(height: 10),
      TextField(controller: _c, minLines: 3, maxLines: 8, maxLength: 1000, decoration: InputDecoration(labelText: Words.tr('Today I noticed')), onChanged: (_) => setState(() {})),
      FilledButton(
          onPressed: p == null || _c.text.trim().isEmpty
              ? null
              : () async {
                  await ref.read(dbProvider).addNote(p.id, _c.text.trim());
                  if (mounted) setState(_c.clear);
                },
          child: const Text('Keep this note')),
      const SizedBox(height: 16),
      for (final n in notes)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: TypedText(n.body),
            subtitle: Text(_day(n.createdAt)),
            trailing: IconButton(
                tooltip: Words.tr('Delete note'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (await _confirm(context, 'Delete this note?', 'This cannot be undone.', 'Delete')) await ref.read(dbProvider).deleteNote(n.id);
                }),
          ),
        ),
    ]);
  }
}

/// Hands a file to the system share sheet, then removes the temporary copy.
Future<void> _share(BuildContext context, String name, List<int> bytes, String mime) async {
  final box = context.findRenderObject() as RenderBox?;
  final f = File('${(await getTemporaryDirectory()).path}/$name');
  await f.writeAsBytes(bytes);
  try {
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: mime)], sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
  } finally {
    if (await f.exists()) await f.delete();
  }
}

class PicturesPage extends ConsumerWidget {
  const PicturesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(creationsProvider).value ?? const [];
    return ParentPage(title: 'Saved pictures', children: [
      if (all.isEmpty) const Padding(padding: EdgeInsets.only(top: 40), child: QuietState(picture: 'pencil', text: 'Pictures your child keeps will appear here.')),
      for (final c in all)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              SizedBox(width: 110, height: 110, child: Image.memory(c.png, cacheWidth: 330, semanticLabel: Words.tr('Picture, ${_day(c.createdAt)}'))),
              const SizedBox(width: 14),
              Expanded(child: Text(_day(c.createdAt))),
              Builder(builder: (b) => IconButton(tooltip: Words.tr('Share or save'), icon: const Icon(Icons.ios_share_rounded), onPressed: () => _share(b, 'littleroots-picture.png', c.png, 'image/png'))),
              IconButton(
                  tooltip: Words.tr('Delete picture'),
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    if (await _confirm(context, 'Delete this picture?', 'It is your child’s work. You may want to ask them first. This cannot be undone.', 'Delete')) await ref.read(dbProvider).deleteCreation(c.id);
                  }),
            ]),
          ),
        ),
    ]);
  }
}

class ParentGuidePage extends ConsumerWidget {
  const ParentGuidePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ParentPage(title: 'Parent guide', children: [
        _p(context, 'Topics marked “Montessori” describe established ideas. Topics marked “LittleRoots” are our own suggestions.'),
        for (final g in ref.watch(contentProvider).parentGuide)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              title: Text(g.title),
              subtitle: Text(g.kind == 'm' ? 'Montessori' : 'LittleRoots'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final b in g.body) _p(context, b)],
            ),
          ),
      ]);
}

/// A plain page that prints well from the share sheet.
String guideHtml(Iterable<RealWorldGuide> all, String Function(String) tr, {String lang = 'en'}) {
  String w(String s) => Words.of(lang, s);
  const e = HtmlEscape();
  final b = StringBuffer('<!doctype html><html lang="$lang"><meta charset="utf-8"><title>LittleRoots</title><style>body{font:16px/1.5 sans-serif;max-width:42em;margin:2em auto;color:#343B32}h1{font-size:24px;margin:0}section{page-break-after:always;padding:1em 0}h2{font-size:16px;margin:1em 0 0}p,ul{margin:.2em 0}</style>');
  for (final g in all) {
    b.write('<section><h1>${e.convert(g.title(lang))}</h1><p>${e.convert(w('Ages ${g.ages}'))}. ${e.convert(tr('sup_${g.supervision}'))}.</p><h2>${e.convert(w('What you need'))}</h2><ul>${g.materials.map((m) => '<li>${e.convert(w(m))}</li>').join()}</ul>');
    for (final (h, t) in [('Get ready', g.prepare), ('Show, slowly', g.demonstrate), ('Let the child explore', g.explore), ('Safety', g.safety)]) {
      b.write('<h2>${e.convert(w(h))}</h2><p>${e.convert(w(t))}</p>');
    }
    b.write('</section>');
  }
  return '$b</html>';
}

class PrintPage extends ConsumerStatefulWidget {
  const PrintPage({super.key});
  @override
  ConsumerState<PrintPage> createState() => _PrintPageState();
}

class _PrintPageState extends ConsumerState<PrintPage> {
  final _picked = <String>{};
  @override
  Widget build(BuildContext context) {
    final c = ref.watch(contentProvider), tr = ref.watch(trProvider), lang = ref.watch(langProvider);
    return ParentPage(
      title: 'Ideas to print or save',
      action: _picked.isEmpty ? null : Builder(builder: (b) => FloatingActionButton.extended(onPressed: () => _share(b, 'littleroots-ideas.html', utf8.encode(guideHtml(_picked.map((i) => c.guides[i]!), tr, lang: lang)), 'text/html'), icon: const Icon(Icons.ios_share_rounded), label: Text('Print or save ${_picked.length}'))),
      children: [
        _p(context, 'Choose some ideas, then print or save them with your device’s share menu.'),
        for (final (cat, _) in realWorldCategories) ...[
          _h(context, tr('c_$cat')),
          for (final g in c.guides.values.where((g) => g.category == cat))
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(g.title(lang)), subtitle: Text('Ages ${g.ages}'), value: _picked.contains(g.id), onChanged: (v) => setState(() => v! ? _picked.add(g.id) : _picked.remove(g.id))),
        ],
      ],
    );
  }
}

class LanguagePage extends ConsumerWidget {
  const LanguagePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider), db = ref.read(dbProvider);
    if (p == null) return const ParentPage(title: 'Language', children: []);
    return ParentPage(title: 'Language', children: [
      _h(context, 'What ${p.nickname} hears and sees'),
      LanguagePicker(value: p.language, onChanged: (v) => db.updateProfile(p.copyWith(language: v))),
      _h(context, 'Also say it in'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ChoiceChip(label: const Text('No second language'), selected: p.secondLanguage == null, padding: const EdgeInsets.all(12), onSelected: (_) => db.updateProfile(p.copyWith(secondLanguage: const Value(null)))),
        for (final e in languages.entries.where((e) => e.key != p.language)) ChoiceChip(label: Text(e.value), selected: p.secondLanguage == e.key, padding: const EdgeInsets.all(12), onSelected: (_) => db.updateProfile(p.copyWith(secondLanguage: Value(e.key)))),
      ]),
      const SizedBox(height: 16),
      _p(context, 'With a second language, each activity shows both titles and Listen speaks one after the other.'),
      _p(context, 'Text in languages other than English has not yet been checked by native-speaking educators. Letter and spelling activities use English words when the language has no set of its own.'),
    ]);
  }
}

class SoundPage extends ConsumerWidget {
  const SoundPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider), set = ref.read(prefsProvider.notifier).set, audio = ref.watch(audioProvider), p = ref.watch(profileProvider), lang = ref.watch(langProvider), access = ref.watch(accessProvider);
    Widget vol(String k, String label, double d) {
      final v = double.tryParse(prefs[k] ?? '') ?? d;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label), Slider(value: v, divisions: 10, label: '${(v * 100).round()} %', semanticFormatterCallback: (x) => '$label ${(x * 100).round()} %', onChanged: (x) => set(k, x.toStringAsFixed(1)))]);
    }

    return ParentPage(title: 'Voice and sound', children: [
      vol('vol.narration', 'Spoken words', 1),
      vol('vol.effects', 'Material sounds', .7),
      vol('vol.ambient', 'Rain, birds and sea', .6),
      const Text('Speed of speech'),
      Slider(value: access.rate, min: .6, max: 1, divisions: 4, label: '${(access.rate * 100).round()} %', onChanged: p == null ? null : (v) => ref.read(dbProvider).updateProfile(p.copyWith(access: access.copy(rate: v).encode()))),
      OutlinedButton.icon(onPressed: () => audio.speak(ref.read(trProvider)('tagline'), lang), icon: const Icon(Icons.volume_up_outlined), label: const Text('Hear the voice')),
      ValueListenableBuilder(
          valueListenable: audio.voiceMissing,
          builder: (_, m, _) => m == null ? const SizedBox(height: 12) : Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('This device has no ${languages[lang]} voice. Words stay on screen. You can add the voice in your device’s text-to-speech settings.', style: TextStyle(color: Theme.of(context).colorScheme.error)))),
      VoiceChooser(audio: audio, chosen: {for (final l in languages.keys) l: prefs['tts.$l']}, onChosen: (l, id) => set('tts.$l', id), show: {lang, 'en', 'ta', 'hi'}, key: ValueKey('voices $lang')),
      _p(context, 'Words are spoken by your device’s own voice. For letter sounds, your own voice is better: say the sound, not the letter name.'),
      const Divider(),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Let my child speak to open places'),
        subtitle: const Text('Adds a hold-to-speak button. Speech is recognised on the device and is not recorded. Every place can also be opened by touch.'),
        value: prefs['voice.on'] == '1',
        onChanged: (v) async {
          if (v) {
            var ok = false;
            try {
              ok = await ref.read(voiceListenerProvider).init();
            } catch (e) {
              debugPrint('voice: $e');
            }
            if (!ok) {
              if (context.mounted) _note(context, 'The microphone or speech recognition is not available on this device, or was not allowed.');
              return;
            }
          }
          await set('voice.on', v ? '1' : '0');
        },
      ),
    ]);
  }
}

/// The voices installed on this device for each language. Choosing one plays it.
class VoiceChooser extends StatefulWidget {
  const VoiceChooser({super.key, required this.audio, required this.chosen, required this.onChosen, this.show = const {'en', 'ta', 'hi'}});
  /// Languages whose voices are listed.
  final Set<String> show;
  final AudioService audio;
  final Map<String, String?> chosen;
  final Future<void> Function(String lang, String id) onChosen;
  @override
  State<VoiceChooser> createState() => _VoiceChooserState();
}

class _VoiceChooserState extends State<VoiceChooser> {
  static const _sample = {'en': 'Hello. Let us pour the water slowly.', 'ta': 'வணக்கம். மெதுவாகத் தண்ணீர் ஊற்றலாம்.', 'hi': 'नमस्ते। चलो, धीरे से पानी डालें।'};
  static const _regions = {'IN': 'India', 'US': 'United States', 'GB': 'United Kingdom', 'AU': 'Australia', 'IE': 'Ireland', 'ZA': 'South Africa', 'LK': 'Sri Lanka', 'SG': 'Singapore', 'MY': 'Malaysia'};
  Map<String, List<DeviceVoice>> _voices = const {};
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _load();
    _life = AppLifecycleListener(onResume: _load); // a voice may have been downloaded meanwhile
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final v = {for (final l in widget.show) l: await widget.audio.voices(l)};
    if (mounted) setState(() => _voices = v);
  }

  @override
  Widget build(BuildContext context) {
    if (_voices.values.every((v) => v.isEmpty)) return const SizedBox.shrink();
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final MapEntry(key: l, value: all) in _voices.entries)
        if (all.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.only(top: 12), child: Text('${languages[l]} voice', style: Theme.of(context).textTheme.titleMedium)),
          RadioGroup<String>(
            groupValue: all.any((v) => v.id == widget.chosen[l]) ? widget.chosen[l] : all.first.id,
            onChanged: (id) async {
              if (id == null) return;
              await widget.onChosen(l, id);
              widget.audio.chosen[l] = id;
              await widget.audio.speak(_sample[l] ?? Words.of(l, _sample['en']!), l);
            },
            child: Column(children: [
              for (final (i, v) in all.take(8).indexed)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: v.id,
                  title: v.name.isEmpty ? Text('Voice ${i + 1}') : TypedText(v.name),
                  subtitle: Text([_regions[v.region] ?? v.region, if (v.natural) 'more natural'].join(' · ')),
                ),
            ]),
          ),
        ],
      const SizedBox(height: 8),
      _p(
          context,
          ios
              ? 'For a more natural voice, open the iPhone or iPad Settings, then Accessibility, Read & Speak (or Spoken Content), Voices. Download one marked Enhanced or Premium. It then appears here and is used first.'
              : 'More voices can be added in the device settings, under Text-to-speech.'),
    ]);
  }
}

class AccessPage extends ConsumerWidget {
  const AccessPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    return ParentPage(title: 'Comfort and access', children: [
      if (p != null) AccessSwitches(value: ref.watch(accessProvider), onChanged: (a) => ref.read(dbProvider).updateProfile(p.copyWith(access: a.encode()))),
      const SizedBox(height: 12),
      _p(context, 'Always on: touch a piece then its place instead of dragging; written words for everything spoken; screen-reader names; keyboard and switch use; your device’s text size and reduced-motion settings.'),
      _p(context, 'Tracing, drawing and size grading depend partly on sight or fine movement. Each of those activities ends with a hands-on idea that has the same aim.'),
    ]);
  }
}

class SessionPage extends ConsumerWidget {
  const SessionPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider), now = ref.watch(prefsProvider)['session.minutes'] ?? '0';
    return ParentPage(title: 'Time and suggestions', children: [
      _h(context, 'A gentle place to stop'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final m in ['0', '10', '15', '20', '30', '45']) ChoiceChip(label: Text(m == '0' ? 'No reminder' : 'After $m min'), selected: now == m, padding: const EdgeInsets.all(12), onSelected: (_) => ref.read(prefsProvider.notifier).set('session.minutes', m))]),
      const SizedBox(height: 10),
      _p(context, 'After this time, the Peace Corner is offered when a piece of work is complete. Nothing is interrupted, locked or counted down.'),
      const Divider(),
      if (p != null)
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Suggestions from past choices'), subtitle: const Text('Uses only what was opened on this device'), value: p.recommendations, onChanged: (v) => ref.read(dbProvider).updateProfile(p.copyWith(recommendations: v))),
      _h(context, 'How suggestions are made'),
      _p(context, '1. Something your child returns to.\n2. The next work on a shelf they like.\n3. Something they opened and left.\n4. A shelf they have not visited.\n5. Anything else for the age group.'),
      _p(context, 'There is no score and no guess about ability. To start again, clear the record in “What was used”.'),
    ]);
  }
}

class ContentPage extends ConsumerStatefulWidget {
  const ContentPage({super.key});
  @override
  ConsumerState<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends ConsumerState<ContentPage> {
  String? _result;
  Future<void> _verify() async {
    setState(() => _result = 'Checking…');
    try {
      final c = await Content.load(rootBundle);
      if (mounted) setState(() => _result = c.problems.isEmpty ? 'All ${c.activities.length} activities and ${c.guides.length} ideas are complete.' : '${c.problems.length} items were skipped:\n${c.problems.join('\n')}');
    } catch (e) {
      if (mounted) setState(() => _result = 'The content could not be read. Please reinstall the app.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(contentProvider), tr = ref.watch(trProvider);
    return ParentPage(title: 'Content on this device', children: [
      _p(context, 'Everything is included in the app and works without the internet. This version has no downloads.'),
      for (final a in areas) ListTile(contentPadding: EdgeInsets.zero, title: Text(tr(a)), trailing: Text('${c.activities.where((x) => x.area == a).length} activities')),
      ListTile(contentPadding: EdgeInsets.zero, title: Text(tr('real_world')), trailing: Text('${c.guides.length} ideas')),
      ListTile(contentPadding: EdgeInsets.zero, title: Text(tr('stories')), trailing: Text('${c.stories.length}')),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: _verify, child: const Text('Check the content')),
      if (_result != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_result!)),
    ]);
  }
}

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kFullLibraryOpen) return ParentPage(title: 'Full library', children: [_p(context, 'Every activity is open in this version. There is nothing to buy.')]);
    final s = ref.watch(storeProvider), store = ref.read(storeProvider.notifier), has = ref.watch(entitledProvider).value ?? false, c = ref.watch(contentProvider);
    final extra = c.activities.where((a) => a.tier != 'free').length;
    return ParentPage(title: 'Full library', children: [
      _p(context, has ? 'The full library is open on this device. Thank you.' : '${c.activities.length - extra} activities, all real-world ideas, the Peace Corner and every privacy and access setting are free. The full library adds $extra more activities.'),
      if (!has)
        for (final p in s.products)
          Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(minTileHeight: 72, title: Text(p.title), subtitle: Text(p.description), trailing: FilledButton(onPressed: s.phase == StorePhase.waiting ? null : () => store.buy(p), child: Text(p.price)))),
      if (s.phase == StorePhase.unavailable) _p(context, 'The store is not available right now. Everything you can already open stays open.'),
      if (s.phase == StorePhase.loading || s.phase == StorePhase.waiting) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      if (s.message != null) _p(context, s.message!),
      OutlinedButton(onPressed: s.phase == StorePhase.waiting ? null : store.restore, child: const Text('Restore a purchase')),
      const SizedBox(height: 14),
      _p(context, 'Monthly and yearly plans renew until you cancel in your Apple or Google account, at least a day before the period ends. A lifetime purchase is paid once.'),
    ]);
  }
}

class PrivacyPage extends ConsumerStatefulWidget {
  const PrivacyPage({super.key});
  @override
  ConsumerState<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends ConsumerState<PrivacyPage> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final p = ref.watch(profileProvider), db = ref.read(dbProvider);
    return ParentPage(title: 'Privacy', children: [
      _p(context, 'All records are encrypted on this device. Nothing is sent to us or anyone else.'),
      if (p != null) ...[
        _h(context, 'Export ${p.nickname}’s record'),
        _p(context, 'Makes a readable file with the profile, record, notes and pictures. The file itself is not encrypted, so choose carefully where it goes.'),
        Builder(
          builder: (b) => OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      try {
                        final j = await db.exportProfile(p.id);
                        if (b.mounted) await _share(b, 'littleroots-export.json', utf8.encode(j), 'application/json');
                      } catch (e) {
                        debugPrint('export: $e');
                        if (context.mounted) _note(context, 'The file could not be made. Please try again.');
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Export')),
        ),
      ],
      _h(context, 'Delete everything'),
      _p(context, 'Removes every profile, record, note, picture and setting from this device, and the key that unlocks them. To remove one child only, use Profiles.'),
      OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: _busy
              ? null
              : () async {
                  if (!await _confirm(context, 'Delete everything?', 'All profiles, records, notes and pictures will be gone. This cannot be undone. A store purchase can be restored later.', 'Delete everything')) return;
                  setState(() => _busy = true);
                  final again = ref.read(restartProvider);
                  await DatabaseOpener.destroy(db);
                  again();
                },
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text('Delete everything')),
      _h(context, 'What you accepted'),
      _p(context, 'Privacy policy ${privacyPolicy.version} and terms ${terms.version}, when you set up the app.'),
    ]);
  }
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});
  static const _qa = [
    ('My child only wants one activity', 'That is fine. Repetition is part of learning. Offer something new when interest fades.'),
    ('Nothing happens when a piece is in another place', 'The materials show it themselves: a cylinder does not fit, a tower looks uneven. Wait a little before helping. The Watch button shows the first moves, then puts your child’s work back.'),
    ('There is no voice', 'Check the volume in Voice and sound, then your device’s text-to-speech settings. Some devices need a voice for your language added.'),
    ('How much time is right?', 'It depends on your child and your day. Short visits followed by the real-world idea work well. Follow your health professional’s advice on screens, especially for the youngest.'),
    ('Is this a Montessori programme?', 'It is inspired by Montessori principles. It does not replace a classroom, a trained teacher or physical materials, and it is not certified.'),
    ('Does it assess my child?', 'No. It keeps a plain record of choices. If you have a question about development, please speak with a professional who knows your child.'),
  ];
  @override
  Widget build(BuildContext context) => ParentPage(title: 'Help', children: [
        for (final (q, a) in _qa) ...[_h(context, q), _p(context, a)],
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => showLicensePage(context: context, applicationName: 'LittleRoots', applicationLegalese: 'BanianTree'), child: const Text('Open-source licences')),
      ]);
}

class _DocPage extends StatelessWidget {
  const _DocPage(this.d);
  final LegalDocument d;
  @override
  Widget build(BuildContext context) => _BackTo('/parent', child: Scaffold(appBar: AppBar(leading: BackButton(onPressed: () => context.go('/parent')), title: Text(d.title)), body: SafeArea(child: Narrow(width: 720, child: DocumentView(d)))));
}
