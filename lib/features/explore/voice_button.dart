import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../app/state.dart';
import '../../core/voice/commands.dart';

/// Turns heard words into text on the device. Replaced by a fake in tests.
class VoiceListener {
  final _stt = SpeechToText();
  bool _ok = false;
  Future<bool> init() async => _ok = _ok || await _stt.initialize(debugLogging: false);

  /// Listens while held. On-device recognition is required: if the phone cannot do that, nothing is heard at all.
  Future<void> start(String lang, void Function(String words, bool done) heard) => _stt.listen(
        onResult: (r) => heard(r.recognizedWords, r.finalResult),
        listenOptions: SpeechListenOptions(onDevice: true, partialResults: true, cancelOnError: true, listenFor: const Duration(seconds: 8), localeId: const {'en': 'en_IN', 'ta': 'ta_IN', 'hi': 'hi_IN', 'zh': 'zh_CN', 'ja': 'ja_JP', 'es': 'es_MX', 'fr': 'fr_FR', 'de': 'de_DE', 'pt': 'pt_BR', 'ru': 'ru_RU', 'ar': 'ar_SA', 'id': 'id_ID', 'ko': 'ko_KR'}[lang]),
      );
  Future<void> stop() => _stt.stop();
}

final voiceListenerProvider = Provider<VoiceListener>((_) => VoiceListener());

/// Press and hold to speak. Shown only when a parent has turned it on; never listens by itself.
class VoiceButton extends ConsumerStatefulWidget {
  const VoiceButton({super.key});
  @override
  ConsumerState<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends ConsumerState<VoiceButton> {
  bool _on = false;
  String _last = '';

  Future<void> _start() async {
    if (_on) return;
    final v = ref.read(voiceListenerProvider);
    setState(() => _on = true);
    _last = '';
    try {
      if (!await v.init() || !_on) return _miss();
      await v.start(ref.read(langProvider), (w, _) => _last = w);
    } catch (e) {
      debugPrint('voice: $e');
      _miss();
    }
  }

  Future<void> _end() async {
    if (!_on) return;
    setState(() => _on = false);
    await ref.read(voiceListenerProvider).stop();
    await Future<void>.delayed(const Duration(milliseconds: 350)); // the last words arrive just after letting go
    if (!mounted) return;
    final c = parseCommand(_last);
    _last = '';
    c == null ? _miss() : runVoiceCommand(context, ref, c);
  }

  void _miss() {
    if (!mounted) return;
    setState(() => _on = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(ref.read(trProvider)('not_heard'))));
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(prefsProvider.select((p) => p['voice.on'])) != '1') return const SizedBox.shrink();
    final tr = ref.watch(trProvider), c = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: tr(_on ? 'listening_now' : 'speak'),
      onTap: () => _on ? _end() : _start(), // a screen reader starts and stops with separate taps
      child: Listener(
        onPointerDown: (_) => _start(),
        onPointerUp: (_) => _end(),
        onPointerCancel: (_) => _end(),
        child: Container(width: 64, height: 64, decoration: BoxDecoration(color: _on ? c.primary : Colors.white, shape: BoxShape.circle, border: Border.all(color: c.primary, width: 2)), child: Icon(_on ? Icons.hearing_rounded : Icons.mic_none_rounded, size: 30, color: _on ? Colors.white : c.primary)),
      ),
    );
  }
}

/// Opens only places a child can also reach by touch.
void runVoiceCommand(BuildContext context, WidgetRef ref, VoiceCommand c) {
  final audio = ref.read(audioProvider);
  switch (c.action) {
    case VoiceAction.stop:
      audio.quiet();
    case VoiceAction.area:
      context.push('/shelf/${c.arg}');
    case VoiceAction.topic:
      context.push('/activity/${c.arg}');
    case VoiceAction.paint:
      context.push('/activity/art_music.finger_paint');
    case VoiceAction.story:
      context.push('/stories');
    case VoiceAction.explore:
      context.go('/explore');
    case VoiceAction.realWorld:
      context.go('/real');
    case VoiceAction.peace:
      context.go('/peace');
    case VoiceAction.classroom:
      context.go('/classroom');
    case VoiceAction.back:
      context.canPop() ? context.pop() : context.go('/classroom');
    case VoiceAction.repeat || VoiceAction.demo:
      audio.speak(ref.read(trProvider)('t2'), ref.read(langProvider));
  }
}
