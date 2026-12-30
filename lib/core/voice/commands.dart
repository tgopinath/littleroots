/// Voice navigation: plain keyword matching on the device. Every command also exists as a touch control.
enum VoiceAction { area, explore, realWorld, peace, classroom, paint, story, repeat, demo, back, stop, topic }

class VoiceCommand {
  const VoiceCommand(this.action, [this.arg]);
  final VoiceAction action;
  final String? arg;
  @override
  bool operator ==(Object other) => other is VoiceCommand && other.action == action && other.arg == arg;
  @override
  int get hashCode => Object.hash(action, arg);
  @override
  String toString() => '$action($arg)';
}

const _rules = <(VoiceAction, String?, List<String>)>[
  (VoiceAction.stop, null, ['stop', 'quiet', 'நிறுத்து', 'रुको', 'बंद']),
  (VoiceAction.repeat, null, ['repeat', 'again', 'say that', 'மீண்டும்', 'திரும்பச் சொல்', 'फिर से', 'दोबारा']),
  (VoiceAction.demo, null, ['show me how', 'how do', 'எப்படி', 'कैसे']),
  (VoiceAction.topic, 'science.habitats', ['animal', 'விலங்கு', 'जानवर']),
  (VoiceAction.topic, 'language.name_fruit', ['fruit', 'பழம்', 'பழங்கள்', 'फल']),
  (VoiceAction.topic, 'art_music.piano', ['piano', 'பியானோ', 'पियानो']),
  (VoiceAction.paint, null, ['paint', 'draw', 'colour', 'color', 'வரை', 'வண்ணம்', 'चित्र', 'रंग']),
  (VoiceAction.story, null, ['story', 'stories', 'கதை', 'कहानी']),
  (VoiceAction.area, 'mathematics', ['math', 'number', 'count', 'கணிதம்', 'கணக்கு', 'எண்', 'गणित', 'गिनती']),
  (VoiceAction.area, 'practical_life', ['practical', 'அன்றாட', 'काम']),
  (VoiceAction.area, 'sensorial', ['senses', 'sensorial', 'புலன்', 'इंद्रिय']),
  (VoiceAction.area, 'language', ['language', 'letters', 'words', 'மொழி', 'எழுத்து', 'भाषा', 'अक्षर']),
  (VoiceAction.area, 'science', ['nature', 'science', 'plants', 'இயற்கை', 'அறிவியல்', 'प्रकृति', 'विज्ञान']),
  (VoiceAction.area, 'art_music', ['music', 'art', 'இசை', 'கலை', 'संगीत', 'कला']),
  (VoiceAction.area, 'grace_courtesy', ['kindness', 'grace', 'அன்பு', 'பண்பு', 'शिष्टाचार']),
  (VoiceAction.realWorld, null, ['real world', 'நிஜ', 'असली']),
  (VoiceAction.area, 'geography', ['our world', 'map', 'geography', 'உலகம்', 'வரைபடம்', 'दुनिया', 'नक्शा']),
  (VoiceAction.peace, null, ['peace', 'rest', 'calm', 'அமைதி', 'शांति', 'आराम']),
  (VoiceAction.explore, null, ['explore', 'தேடு', 'खोज']),
  (VoiceAction.back, null, ['go back', 'back', 'பின்', 'पीछे', 'वापस']),
  (VoiceAction.classroom, null, ['classroom', 'home', 'shelf', 'வகுப்பறை', 'कक्षा', 'घर']),
];

VoiceCommand? parseCommand(String heard) {
  final s = ' ${heard.toLowerCase().replaceAll(RegExp(r'[.,!?।]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';
  for (final (a, arg, words) in _rules) {
    // A word may carry an ending (animals, விலங்குகள்), so only its start must match.
    if (words.any((w) => s.contains(' $w'))) return VoiceCommand(a, arg);
  }
  return null;
}
