import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/core/audio/audio.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('littleroots/speech');
  final calls = <MethodCall>[];
  var answer = 'done';
  setUp(() {
    calls.clear();
    answer = 'done';
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return c.method == 'speak' ? answer : null;
    });
  });

  test('speaks in the Indian voice of the language, with a caption while it lasts', () async {
    final a = AudioService()..narration = .5, seen = <String?>[];
    a.caption.addListener(() => seen.add(a.caption.value));
    await a.speak('வணக்கம்', 'ta', slow: true);
    final arg = calls.last.arguments as Map;
    expect((arg['text'], arg['lang'], arg['volume']), ('வணக்கம்', 'ta-IN', .5));
    expect(arg['rate'], closeTo(.85 * .7, .001));
    expect(seen, ['வணக்கம்', null]);
    expect(a.voiceMissing.value, isNull);
  });

  test('a missing voice is reported and the caption stays long enough to read', () async {
    answer = 'missing';
    final a = AudioService(), w = Stopwatch()..start();
    await a.speak('hi', 'hi');
    expect(a.voiceMissing.value, 'hi-IN');
    expect(w.elapsedMilliseconds, greaterThan(1400));
  });

  test('silent narration never reaches the voice', () async {
    await (AudioService()..narration = 0).speak('a', 'en');
    expect(calls.where((c) => c.method == 'speak'), isEmpty);
  });
}
