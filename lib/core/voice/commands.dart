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
  (VoiceAction.stop, null, ['stop', 'quiet', 'நிறுத்து', 'रुको', 'बंद',
      '停', '止まって', 'とめて', 'parar', 'para', 'arrête', 'halt', 'pare', 'стоп', 'хватит', 'توقف', 'قف', 'berhenti', '멈춰', '그만']),
  (VoiceAction.repeat, null, ['repeat', 'again', 'say that', 'மீண்டும்', 'திரும்பச் சொல்', 'फिर से', 'दोबारा',
      '再来', '再说', 'もう一度', 'もういちど', 'otra vez', 'repite', 'encore', 'répète', 'nochmal', 'wiederhol', 'de novo', 'repete', 'ещё раз', 'повтори', 'مرة أخرى', 'أعد', 'lagi', 'ulangi', '다시', '한 번 더']),
  (VoiceAction.demo, null, ['show me how', 'how do', 'எப்படி', 'कैसे',
      '怎么', 'どうやって', 'cómo', 'comment', 'wie geht', 'wie macht', 'como', 'как ', 'كيف', 'bagaimana', '어떻게']),
  (VoiceAction.topic, 'science.habitats', ['animal', 'விலங்கு', 'जानवर',
      '动物', 'どうぶつ', '動物', 'animaux', 'tier', 'bicho', 'живот', 'звер', 'حيوان', 'الحيوان', 'hewan', 'binatang', '동물']),
  (VoiceAction.topic, 'language.name_fruit', ['fruit', 'பழம்', 'பழங்கள்', 'फल',
      '水果', 'くだもの', '果物', 'fruta', 'obst', 'frucht', 'früchte', 'фрукт', 'فاكهة', 'الفاكهة', 'فواكه', 'buah', '과일']),
  (VoiceAction.topic, 'art_music.piano', ['piano', 'பியானோ', 'पियानो',
      '钢琴', 'ピアノ', 'klavier', 'пианино', 'بيانو', 'البيانو', '피아노']),
  (VoiceAction.paint, null, ['paint', 'draw', 'colour', 'color', 'வரை', 'வண்ணம்', 'चित्र', 'रंग',
      '画', '絵', 'おえかき', 'pintar', 'dibujar', 'peindre', 'dessin', 'malen', 'zeichnen', 'desenhar', 'рисов', 'краск', 'رسم', 'ارسم', 'تلوين', 'gambar', 'warna', '그림', '색칠']),
  (VoiceAction.story, null, ['story', 'stories', 'கதை', 'कहानी',
      '故事', 'おはなし', 'お話', 'cuento', 'historia', 'histoire', 'conte', 'geschichte', 'história', 'сказк', 'истори', 'قصة', 'قصص', 'cerita', '이야기']),
  (VoiceAction.area, 'mathematics', ['math', 'number', 'count', 'கணிதம்', 'கணக்கு', 'எண்', 'गणित', 'गिनती',
      '数学', '数数', '数字', 'さんすう', '算数', 'すうじ', 'かぞえ', 'matemática', 'número', 'contar', 'nombre', 'compter', 'mathe', 'zahl', 'zählen', 'матем', 'числ', 'счита', 'счёт', 'رياضيات', 'الرياضيات', 'أرقام', 'عد', 'matematika', 'angka', 'hitung', '수학', '숫자']),
  (VoiceAction.area, 'practical_life', ['practical', 'அன்றாட', 'काम',
      '日常', 'せいかつ', '生活', 'vida práctica', 'vie pratique', 'alltag', 'vida prática', 'быт', 'حياة عملية', 'praktis', '생활']),
  (VoiceAction.area, 'sensorial', ['senses', 'sensorial', 'புலன்', 'इंद्रिय',
      '感官', 'かんかく', '感覚', 'sentidos', 'sens', 'sinne', 'чувств', 'الحواس', 'حواس', 'indra', '감각']),
  (VoiceAction.area, 'language', ['language', 'letters', 'words', 'மொழி', 'எழுத்து', 'भाषा', 'अक्षर',
      '语言', '字母', 'ことば', '言葉', 'もじ', 'lenguaje', 'letras', 'langage', 'lettres', 'sprache', 'buchstab', 'linguagem', 'язык', 'букв', 'لغة', 'اللغة', 'حروف', 'bahasa', 'huruf', '언어', '글자']),
  (VoiceAction.area, 'science', ['nature', 'science', 'plants', 'இயற்கை', 'அறிவியல்', 'प्रकृति', 'विज्ञान',
      '自然', '科学', 'しぜん', 'かがく', 'naturaleza', 'ciencia', 'natur', 'ciência', 'природ', 'наук', 'طبيعة', 'الطبيعة', 'علوم', 'alam', 'sains', '자연', '과학']),
  (VoiceAction.area, 'art_music', ['music', 'art', 'இசை', 'கலை', 'संगीत', 'कला',
      '音乐', '艺术', 'おんがく', '音楽', 'música', 'arte', 'musique', 'musik', 'kunst', 'музык', 'искусств', 'موسيقى', 'الموسيقى', 'فن', 'seni', '음악', '미술']),
  (VoiceAction.area, 'grace_courtesy', ['kindness', 'grace', 'அன்பு', 'பண்பு', 'शिष्टाचार',
      '友善', '礼貌', 'やさしさ', '親切', 'amabilidad', 'gentillesse', 'freundlich', 'gentileza', 'доброт', 'لطف', 'اللطف', 'kebaikan', '친절']),
  (VoiceAction.realWorld, null, ['real world', 'நிஜ', 'असली',
      '真实', '生活中', 'ほんとうの', 'mundo real', 'monde réel', 'echte welt', 'реальн', 'العالم الحقيقي', 'dunia nyata', '진짜 세상', '현실']),
  (VoiceAction.area, 'geography', ['our world', 'map', 'geography', 'உலகம்', 'வரைபடம்', 'दुनिया', 'नक्शा',
      '世界', '地图', 'せかい', '地図', 'mundo', 'mapa', 'monde', 'carte', 'welt', 'karte', 'мир', 'карта', 'عالم', 'العالم', 'خريطة', 'dunia', 'peta', '세계', '지도']),
  (VoiceAction.peace, null, ['peace', 'rest', 'calm', 'அமைதி', 'शांति', 'आराम',
      '安静', '休息', 'やすむ', 'しずか', 'paz', 'descanso', 'calma', 'paix', 'calme', 'repos', 'ruhe', 'pause', 'мир и', 'отдых', 'тихо', 'هدوء', 'راحة', 'damai', 'istirahat', 'tenang', '쉬', '조용']),
  (VoiceAction.explore, null, ['explore', 'தேடு', 'खोज',
      '探索', 'さがす', 'たんけん', 'explorar', 'explorer', 'entdeck', 'erkund', 'исслед', 'استكشف', 'استكشاف', 'jelajah', '탐험']),
  (VoiceAction.back, null, ['go back', 'back', 'பின்', 'पीछे', 'वापस',
      '返回', '回去', 'もどる', '戻る', 'atrás', 'volver', 'retour', 'zurück', 'voltar', 'назад', 'رجوع', 'ارجع', 'kembali', '뒤로']),
  (VoiceAction.classroom, null, ['classroom', 'home', 'shelf', 'வகுப்பறை', 'कक्षा', 'घर',
      '教室', '回家', 'きょうしつ', 'おうち', 'salón', 'clase', 'inicio', 'classe', 'maison', 'klassenzimmer', 'sala de aula', 'início', 'класс', 'домой', 'الفصل', 'البيت', 'kelas', 'rumah', '교실', '집']),
];

final _noSpaces = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff]');

VoiceCommand? parseCommand(String heard) {
  final s = ' ${heard.toLowerCase().replaceAll(RegExp(r'[.,!?।。、！？¡¿]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim()} ';
  for (final (a, arg, words) in _rules) {
    // A word may carry an ending (animals, விலங்குகள்), so only its start must match. Chinese and Japanese have no spaces.
    if (words.any((w) => s.contains(_noSpaces.hasMatch(w) ? w : ' $w'))) return VoiceCommand(a, arg);
  }
  return null;
}
