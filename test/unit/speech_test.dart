import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:littleroots/core/audio/audio.dart';
import 'package:littleroots/features/parent/parent.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('littleroots/speech');
  final calls = <MethodCall>[];
  var answer = 'done';
  List<Object?> list = const [];
  setUp(() {
    calls.clear();
    list = const [];
    answer = 'done';
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return c.method == 'speak' ? answer : c.method == 'voices' ? list : null;
    });
  });

  test('speaks in the Indian voice of the language, with a caption while it lasts', () async {
    final a = AudioService()..narration = .5, seen = <String?>[];
    a.caption.addListener(() => seen.add(a.caption.value));
    await a.speak('வணக்கம்', 'ta', slow: true);
    final arg = calls.last.arguments as Map;
    expect((arg['text'], arg['lang'], arg['volume']), ('வணக்கம்', 'ta-IN', .5));
    expect(arg['rate'], closeTo(.85 * .85 * .75, .001));
    expect(arg['pitch'], lessThan(1));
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

  test('the chosen voice is sent only for its own language', () async {
    final a = AudioService()..chosen['en'] = 'warm';
    await a.speak('hello', 'en');
    expect((calls.last.arguments as Map)['voice'], 'warm');
    await a.speak('नमस्ते', 'hi');
    expect((calls.last.arguments as Map)['voice'], isNull);
  });

  testWidgets('a grown-up can choose a voice and hears it at once', (t) async {
    list = [
      {'id': 'a', 'name': 'Samantha', 'region': 'US', 'natural': false},
      {'id': 'b', 'name': 'Rishi', 'region': 'IN', 'natural': true},
    ];
    final a = AudioService(), saved = <String, String>{};
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: VoiceChooser(audio: a, chosen: const {}, onChosen: (l, id) async => saved[l] = id)))));
    await t.pump();
    await t.pump();
    expect(find.text('Samantha'), findsNWidgets(3));
    expect(find.text('India · more natural'), findsNWidgets(3));
    await t.tap(find.text('Rishi').first);
    await t.pump();
    expect(saved, {'en': 'b'});
    expect((calls.lastWhere((c) => c.method == 'speak').arguments as Map)['voice'], 'b');
  });

  test('silent narration never reaches the voice', () async {
    await (AudioService()..narration = 0).speak('a', 'en');
    expect(calls.where((c) => c.method == 'speak'), isEmpty);
  });
}
