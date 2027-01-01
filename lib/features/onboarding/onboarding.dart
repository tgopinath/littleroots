import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/lang/words.dart';
import '../../app/app.dart';
import '../../app/state.dart';
import '../../core/privacy/documents.dart';
import '../../core/theme/tokens.dart';
import '../../engine/activities/common.dart';
import '../../shared/components/components.dart';

const avatars = ['elephant', 'owl', 'butterfly', 'turtle', 'rabbit', 'peacock', 'fish', 'squirrel', 'tree', 'sunflower', 'boat', 'kite'];
const ageGroups = ['2-3', '3-4', '4-6', '6-8'];

/// The mark on a plain page, then straight to where this family left off.
class StartPage extends ConsumerStatefulWidget {
  const StartPage({super.key});
  @override
  ConsumerState<StartPage> createState() => _StartPageState();
}

class _StartPageState extends ConsumerState<StartPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final (_, all) = await (Future<void>.delayed(const Duration(milliseconds: 700)), ref.read(dbProvider).watchProfiles().first).wait;
    var current = true;
    for (final d in [privacyPolicy, terms]) {
      current = current && await ref.read(dbProvider).hasConsent(d.id, d.version);
    }
    if (!mounted) return;
    context.go(all.isEmpty ? '/welcome' : !current ? '/changes' : all.length > 1 ? '/who' : '/classroom');
  }

  @override
  Widget build(BuildContext context) => const SplashView();
}

/// Shown to a family already using the app when the privacy policy or terms have a new version.
class DocumentsChanged extends ConsumerWidget {
  const DocumentsChanged({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Narrow(
            width: 560,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(header: true, child: Text('For grown-ups: our documents have changed', style: t.headlineMedium)),
              const SizedBox(height: 12),
              Text('Please read the new versions before your child continues. Nothing on this device has been lost.', style: t.bodyLarge),
              const SizedBox(height: 12),
              for (final d in [privacyPolicy, terms]) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => showDocument(context, d), child: Text('Read the ${d.title.toLowerCase()} (${d.version})'))),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  for (final d in [privacyPolicy, terms]) {
                    await ref.read(dbProvider).recordConsent(d.id, d.version);
                  }
                  if (context.mounted) context.go('/');
                },
                child: const Text('I am the parent or guardian and I agree'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// For the grown-up, once. Four short pages; nothing is asked that the app does not need.
class ParentOnboarding extends ConsumerStatefulWidget {
  const ParentOnboarding({super.key});
  @override
  ConsumerState<ParentOnboarding> createState() => _ParentOnboardingState();
}

class _ParentOnboardingState extends ConsumerState<ParentOnboarding> {
  int _step = 0;
  final _name = TextEditingController();
  String _avatar = 'elephant', _age = '3-4', _lang = deviceLanguage();
  Access _access = const Access();
  bool _agree = false, _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _can => !_saving && switch (_step) { 1 => _name.text.trim().isNotEmpty, 3 => _agree, _ => true };

  Future<void> _next() async {
    if (_step < 3) return setState(() => _step++);
    setState(() => _saving = true);
    final db = ref.read(dbProvider);
    for (final d in [privacyPolicy, terms]) {
      await db.recordConsent(d.id, d.version);
    }
    final p = await db.addProfile(nickname: _name.text.trim(), avatar: _avatar, ageGroup: _age, language: _lang);
    await db.updateProfile(p.copyWith(access: _access.encode()));
    await ref.read(prefsProvider.notifier).set('profile', p.id);
    if (mounted) context.go('/tour');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget h(String s) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Semantics(header: true, child: Text(s, style: t.headlineMedium)));
    Widget p(String s) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(s, style: t.bodyLarge));
    final pages = <List<Widget>>[
      [
        Center(child: Image.asset('assets/brand/logo.png', height: 110, excludeFromSemantics: true)),
        const SizedBox(height: 20),
        h('Welcome to LittleRoots'),
        p('A calm place for children aged 2 to 8 to choose, try, repeat and put away. It is inspired by Montessori principles.'),
        p('It works best beside real things: real water, real buttons, real leaves. Most activities end with an idea to try together at home.'),
        p('There are no scores, no prizes, no advertisements and no hurry. LittleRoots is not a school and is not certified by any Montessori organisation.'),
      ],
      [
        h('Who will use it?'),
        TextField(controller: _name, maxLength: 24, textCapitalization: TextCapitalization.words, autocorrect: false, decoration: InputDecoration(labelText: Words.tr('A name to call them'), helperText: Words.tr('A nickname is enough. No surname or birthday needed.'), helperMaxLines: 2), onChanged: (_) => setState(() {})),
        const SizedBox(height: 18),
        Text('Their picture', style: t.titleMedium),
        const SizedBox(height: 8),
        AvatarPicker(value: _avatar, onChanged: (v) => setState(() => _avatar = v)),
        const SizedBox(height: 18),
        Text('Age', style: t.titleMedium),
        const SizedBox(height: 8),
        AgePicker(value: _age, onChanged: (v) => setState(() => _age = v)),
        const SizedBox(height: 8),
        p('This only changes what is suggested. Every shelf stays open.'),
      ],
      [
        h('Language and comfort'),
        Text('The child hears and sees', style: t.titleMedium),
        const SizedBox(height: 8),
        LanguagePicker(value: _lang, onChanged: (v) => setState(() => _lang = v)),
        const SizedBox(height: 20),
        AccessSwitches(value: _access, onChanged: (v) => setState(() => _access = v)),
        const SizedBox(height: 8),
        p('You can change all of this later. Dragging is never required: touch a piece, then touch its place.'),
      ],
      [
        h('Your family’s privacy'),
        p('Everything stays on this device: the nickname, picture, age group, which activities were used, your notes and saved pictures. The file is encrypted.'),
        p('LittleRoots has no accounts, no analytics and no advertising, and nothing is sent to us. The microphone is off unless you turn it on.'),
        p('You can export or delete everything at any time in Grown-ups > Privacy.'),
        Wrap(spacing: 8, children: [for (final d in [privacyPolicy, terms]) TextButton(onPressed: () => showDocument(context, d), child: Text('Read the ${d.title.toLowerCase()}'))]),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          title: Text('I am this child’s parent or guardian. I have read the privacy policy and agree to the terms.', style: t.bodyLarge),
        ),
      ],
    ];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (did, _) => did ? null : setState(() => _step--),
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(child: SingleChildScrollView(key: ValueKey(_step), padding: const EdgeInsets.fromLTRB(24, 28, 24, 16), child: Narrow(width: 560, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: pages[_step])))),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Narrow(
                width: 560,
                child: Row(children: [
                  if (_step > 0) OutlinedButton(onPressed: () => setState(() => _step--), child: const Text('Back')),
                  const SizedBox(width: 12),
                  Expanded(child: FilledButton(onPressed: _can ? _next : null, child: Text(_step == 3 ? 'Open the classroom' : 'Continue'))),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class AvatarPicker extends StatelessWidget {
  const AvatarPicker({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in avatars) FocusTap(label: Words.tr(a), selected: a == value, radius: 34, onTap: () => onChanged(a), child: Container(width: 68, height: 68, padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: ObjectImage(a))),
      ]);
}

class AgePicker extends StatelessWidget {
  const AgePicker({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [for (final a in ageGroups) ChoiceChip(label: Text('${a.replaceAll('-', ' to ')} years'), selected: a == value, onSelected: (_) => onChanged(a), materialTapTargetSize: MaterialTapTargetSize.padded, padding: const EdgeInsets.all(12))]);
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [for (final e in languages.entries) ChoiceChip(label: Text(e.value), selected: e.key == value, onSelected: (_) => onChanged(e.key), padding: const EdgeInsets.all(12))]);
}

class AccessSwitches extends StatelessWidget {
  const AccessSwitches({super.key, required this.value, required this.onChanged});
  final Access value;
  final ValueChanged<Access> onChanged;
  @override
  Widget build(BuildContext context) {
    Widget s(String t, String sub, bool v, Access Function(bool) f) => SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t), subtitle: Text(sub), value: v, onChanged: (x) => onChanged(f(x)));
    return Column(children: [
      s('Names on pieces', 'Writes the colour or object name, useful for colour vision differences', value.labels, (v) => value.copy(labels: v)),
      s('High contrast', 'Darker text and outlined pieces', value.contrast, (v) => value.copy(contrast: v)),
      s('Still pictures', 'Stops moving scenes and transitions', value.still, (v) => value.copy(still: v)),
      s('Left-handed layout', 'Puts the tray and buttons on the other side', value.left, (v) => value.copy(left: v)),
    ]);
  }
}

/// Four pictures for the child. Each can be heard; any can be skipped.
class ChildTour extends ConsumerStatefulWidget {
  const ChildTour({super.key});
  @override
  ConsumerState<ChildTour> createState() => _ChildTourState();
}

class _ChildTourState extends ConsumerState<ChildTour> {
  int _i = 0;
  static const _pics = ['books', 'ear', 'cube', 'basket'];
  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider), lang = ref.watch(langProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(children: [
                Expanded(flex: 3, child: AnimatedSwitcher(duration: motion(ref, context), child: ObjectImage(_pics[_i], key: ValueKey(_i)))),
                const SizedBox(height: 20),
                Expanded(flex: 2, child: SingleChildScrollView(child: Text(tr('t${_i + 1}'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium!.copyWith(fontWeight: FontWeight.w400)))),
              ]),
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var k = 0; k < 4; k++) Container(margin: const EdgeInsets.all(5), width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: k == _i ? LrColors.forest : LrColors.woodLight))]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Narrow(
              width: 460,
              child: Row(children: [
                Expanded(child: KidButton(label: tr('listen'), icon: Icons.volume_up_outlined, onTap: () => ref.read(audioProvider).speak(tr('t${_i + 1}'), lang))),
                const SizedBox(width: 12),
                Expanded(
                    child: KidButton(
                        label: tr(_i == 3 ? 'start' : 'next'),
                        icon: Icons.arrow_forward_rounded,
                        primary: true,
                        onTap: () {
                          ref.read(audioProvider).stopSpeaking();
                          _i == 3 ? context.go('/classroom') : setState(() => _i++);
                        })),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class WhoPage extends ConsumerWidget {
  const WhoPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(profilesProvider).value ?? const [];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Text(ref.watch(trProvider)('who'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 28),
              Wrap(spacing: 24, runSpacing: 24, alignment: WrapAlignment.center, children: [
                for (final p in all)
                  FocusTap(
                    label: p.nickname,
                    onTap: () async {
                      await ref.read(prefsProvider.notifier).set('profile', p.id);
                      if (context.mounted) context.go('/classroom');
                    },
                    child: SizedBox(
                      width: 140,
                      child: Column(children: [
                        Container(width: 120, height: 120, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: LrColors.wood, width: 3)), child: ObjectImage(p.avatar)),
                        const SizedBox(height: 8),
                        TypedText(p.nickname, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                      ]),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
