import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One voice installed on this device. [natural] marks the larger, more lifelike ones.
typedef DeviceVoice = ({String id, String name, String region, bool natural});

/// Interaction sounds, one ambient loop and narration, each with its own volume. Nothing plays unless the child asks.
class AudioService {
  AudioService({this.enabled = true});

  /// False in tests, where no platform plugins exist.
  final bool enabled;
  double effects = .7, ambient = .6, narration = 1, rate = .85;
  /// The voice a grown-up chose for each language. Without one, the device side picks the best it has.
  final chosen = <String, String>{};
  final caption = ValueNotifier<String?>(null);
  final loopName = ValueNotifier<String?>(null);
  final voiceMissing = ValueNotifier<String?>(null);

  final _pool = <AudioPlayer>[];
  int _next = 0;
  AudioPlayer? _loop;
  static const _voice = MethodChannel('littleroots/speech');
  int _ticket = 0;
  Set<String>? _recorded;

  Future<void> play(String name, {double gain = 1}) async {
    if (!enabled || effects == 0) return;
    try {
      if (_pool.length < 6) _pool.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
      final p = _pool[_next++ % _pool.length];
      await p.stop();
      await p.play(AssetSource('audio/$name.wav'), volume: effects * gain, mode: PlayerMode.mediaPlayer);
    } catch (e) {
      debugPrint('sound $name: $e');
    }
  }

  Future<void> startLoop(String name, {bool effect = false}) async {
    loopName.value = name;
    if (!enabled) return;
    try {
      _loop ??= AudioPlayer();
      await _loop!.setReleaseMode(ReleaseMode.loop);
      await _loop!.play(AssetSource('audio/$name.m4a'), volume: effect ? effects : ambient);
    } catch (e) {
      debugPrint('loop $name: $e');
    }
  }

  Future<void> stopLoop() async {
    loopName.value = null;
    try {
      await _loop?.stop();
    } catch (_) {}
  }

  /// A calm adult voice: a little slower and lower than the device's own setting.
  static const _pace = .85, _pitch = .94;
  static const _locale = {
    'en': 'en-IN', 'ta': 'ta-IN', 'hi': 'hi-IN', 'zh': 'zh-CN', 'ja': 'ja-JP', 'es': 'es-MX', 'fr': 'fr-FR', 'de': 'de-DE', //
    'pt': 'pt-BR', 'ru': 'ru-RU', 'ar': 'ar-SA', 'id': 'id-ID', 'ko': 'ko-KR',
  };

  /// Speaks [text] and shows it as a caption. A recording at `assets/narration/LANG/KEY.m4a` is preferred when it exists.
  Future<void> speak(String text, String lang, {String? key, bool slow = false}) async {
    if (text.isEmpty) return;
    final t = ++_ticket;
    caption.value = text;
    if (!enabled || narration == 0) {
      if (enabled) await Future<void>.delayed(Duration(milliseconds: 1200 + text.length * 60));
      if (t == _ticket) caption.value = null;
      return;
    }
    try {
      await _voice.invokeMethod<void>('stop');
      if (key != null && await _hasRecording('$lang/$key')) {
        final p = AudioPlayer();
        await p.play(AssetSource('narration/$lang/$key.m4a'), volume: narration);
        await p.onPlayerComplete.first.timeout(const Duration(seconds: 30), onTimeout: () {});
        await p.dispose();
      } else {
        final loc = _locale[lang] ?? lang, how = await _voice.invokeMethod<String>('speak', {'text': text, 'lang': loc, 'voice': chosen[lang], 'rate': _pace * rate * (slow ? .75 : 1), 'pitch': _pitch, 'volume': narration});
        voiceMissing.value = how == 'missing' ? loc : null;
        if (how == 'missing' && t == _ticket) await Future<void>.delayed(Duration(milliseconds: 1500 + text.length * 60)); // the caption still helps
      }
    } catch (e) {
      debugPrint('speak: $e');
    }
    if (t == _ticket) caption.value = null;
  }

  /// Voices installed for [lang], best first.
  Future<List<DeviceVoice>> voices(String lang) async {
    if (!enabled) return const [];
    try {
      final l = await _voice.invokeListMethod<Map<Object?, Object?>>('voices', {'lang': _locale[lang] ?? lang}) ?? const [];
      return [for (final v in l) (id: v['id']! as String, name: v['name']! as String, region: v['region']! as String, natural: v['natural'] == true)];
    } catch (e) {
      debugPrint('voices: $e');
      return const [];
    }
  }

  Future<bool> _hasRecording(String k) async {
    _recorded ??= (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().where((a) => a.startsWith('assets/narration/')).toSet();
    return _recorded!.contains('assets/narration/$k.m4a');
  }

  Future<void> stopSpeaking() async {
    _ticket++;
    caption.value = null;
    if (!enabled) return;
    try {
      await _voice.invokeMethod<void>('stop');
    } catch (_) {}
  }

  Future<void> quiet() async => (stopSpeaking(), stopLoop()).wait;
}
