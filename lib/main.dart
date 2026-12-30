import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/state.dart';
import 'core/database/database.dart';
import 'core/theme/tokens.dart';
import 'engine/activity_engine/content.dart';
import 'features/parent/parent.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Andika', 'NotoTamil', 'NotoDeva', 'NotoEmoji']) {
      yield LicenseEntryWithLineBreaks([f], await rootBundle.loadString('assets/fonts/$f-OFL.txt'));
    }
  });
  runApp(const Boot());
}

/// Opens storage and content. If either fails the family sees a plain message and can try again; nothing is ever wiped.
class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  late Future<(AppDatabase, Map<String, String>, Content)> _ready = _open();

  static Future<(AppDatabase, Map<String, String>, Content)> _open() async {
    final (db, content) = await (DatabaseOpener.open(), Content.load(rootBundle)).wait;
    return (db, await db.allPrefs(), content);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _ready,
        builder: (context, s) {
          if (s.hasData) {
            final (db, prefs, content) = s.data!;
            return ProviderScope(
              key: ObjectKey(db),
              overrides: [dbProvider.overrideWithValue(db), contentProvider.overrideWithValue(content), prefsProvider.overrideWith(() => Prefs(prefs)), restartProvider.overrideWithValue(() => setState(() => _ready = _open()))],
              child: const LittleRootsApp(),
            );
          }
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            home: s.hasError ? BootError(onRetry: () => setState(() => _ready = _open()), onFresh: () async {
                    await DatabaseOpener.destroy(null);
                    if (mounted) setState(() => _ready = _open());
                  }) : const SplashView(),
          );
        },
      );
}

class BootError extends StatelessWidget {
  const BootError({super.key, required this.onRetry, required this.onFresh});
  final VoidCallback onRetry, onFresh;

  Future<void> _ask(BuildContext context) async {
    final c = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Start without saved data?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [const Text('For grown-ups. Profiles, notes and pictures on this device will be deleted for good. Type DELETE to continue.'), const SizedBox(height: 12), TextField(controller: c)]),
        actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')), TextButton(onPressed: () => Navigator.pop(d, c.text.trim() == 'DELETE'), child: const Text('Delete and start'))],
      ),
    );
    if (yes == true) onFresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.spa_outlined, size: 64, color: LrColors.forest),
                const SizedBox(height: 16),
                Text('LittleRoots could not open', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('Your saved profiles and pictures have not been changed. Close other apps or free some space, then try again.', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(onPressed: onRetry, child: const Text('Try again')),
                const SizedBox(height: 8),
                TextButton(onPressed: () => _ask(context), child: const Text('It still does not open')),
              ]),
            ),
          ),
        ),
      );
}
