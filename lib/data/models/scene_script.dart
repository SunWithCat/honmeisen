// ╔═══════════════════════════════════════════════════════════════╗
// ║  本命線 — 剧本契约                                           ║
// ║  播放器只认这份结构，不解析自然语言。                         ║
// ║  "奇迹不会不降临的，只要相信着。" —— Little Busters!         ║
// ╚═══════════════════════════════════════════════════════════════╝
enum LucyEmotion { gentle, happy, serious, troubled, faded }

enum SceneBackground {
  roomNight,
  roomNightRain,
  roomDusk,
  roomMorning,
  sky,
  voidBg,
}

class ChoiceOption {
  const ChoiceOption({required this.id, required this.text});

  final String id;
  final String text;

  Map<String, dynamic> toJson() => {'id': id, 'text': text};

  factory ChoiceOption.fromJson(Map<String, dynamic> json) {
    return ChoiceOption(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
    );
  }
}

sealed class SceneBeat {
  const SceneBeat();

  Map<String, dynamic> toJson();

  factory SceneBeat.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? '').toString();
    switch (type) {
      case 'narration':
        return NarrationBeat(text: (json['text'] ?? '').toString());
      case 'line':
      case 'dialogue':
        return LineBeat(
          speaker: (json['speaker'] ?? 'Lucy').toString(),
          emotion: (json['emotion'] ?? 'gentle').toString(),
          text: (json['text'] ?? '').toString(),
        );
      case 'choice':
        final raw = json['options'];
        final options = <ChoiceOption>[];
        if (raw is List) {
          for (final item in raw) {
            if (item is Map<String, dynamic>) {
              options.add(ChoiceOption.fromJson(item));
            } else if (item is Map) {
              options.add(
                ChoiceOption.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
        return ChoiceBeat(
          prompt: (json['prompt'] ?? '').toString(),
          options: options,
        );
      default:
        throw FormatException('未知 beat 类型: $type');
    }
  }
}

class NarrationBeat extends SceneBeat {
  const NarrationBeat({required this.text});

  final String text;

  @override
  Map<String, dynamic> toJson() => {'type': 'narration', 'text': text};
}

class LineBeat extends SceneBeat {
  const LineBeat({
    required this.speaker,
    required this.emotion,
    required this.text,
  });

  final String speaker;
  final String emotion;
  final String text;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'line',
    'speaker': speaker,
    'emotion': emotion,
    'text': text,
  };
}

class ChoiceBeat extends SceneBeat {
  const ChoiceBeat({required this.prompt, required this.options});

  final String prompt;
  final List<ChoiceOption> options;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'choice',
    'prompt': prompt,
    'options': options.map((o) => o.toJson()).toList(),
  };
}

class SceneScript {
  static const prologueDate = 'prologue';

  static String recapDate(int year) => 'recap-$year';

  static bool isDayDate(String date) => tryParseDayDate(date) != null;

  static DateTime? tryParseDayDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static bool isRecapDate(String date) =>
      date.startsWith('recap-') && int.tryParse(date.substring(6)) != null;

  const SceneScript({
    required this.date,
    required this.title,
    required this.routeHint,
    required this.endingHint,
    required this.background,
    required this.bgm,
    required this.beats,
  });

  final String date;
  final String title;
  final String routeHint;
  final String endingHint;
  final String background;
  final String bgm;
  final List<SceneBeat> beats;

  bool get isPrologue => date == prologueDate;

  LucyEmotion get openingEmotion {
    for (final beat in beats) {
      if (beat is LineBeat) return parseEmotion(beat.emotion);
    }
    return LucyEmotion.gentle;
  }

  SceneScript copyWith({
    String? date,
    String? title,
    String? routeHint,
    String? endingHint,
    String? background,
    String? bgm,
    List<SceneBeat>? beats,
  }) {
    return SceneScript(
      date: date ?? this.date,
      title: title ?? this.title,
      routeHint: routeHint ?? this.routeHint,
      endingHint: endingHint ?? this.endingHint,
      background: background ?? this.background,
      bgm: bgm ?? this.bgm,
      beats: beats ?? this.beats,
    );
  }

  /// 保证至少能播完，最后一定有选项。空白剧本会变成温柔的降级页。
  SceneScript ensuredPlayable() {
    final cleaned = <SceneBeat>[];
    for (final beat in beats) {
      if (beat is ChoiceBeat) {
        final options = beat.options
            .where((o) => o.id.trim().isNotEmpty && o.text.trim().isNotEmpty)
            .take(2)
            .toList();
        if (options.isEmpty) continue;
        cleaned.add(ChoiceBeat(prompt: beat.prompt, options: options));
      } else if (beat is NarrationBeat && beat.text.trim().isNotEmpty) {
        cleaned.add(beat);
      } else if (beat is LineBeat && beat.text.trim().isNotEmpty) {
        cleaned.add(beat);
      }
    }
    if (cleaned.isEmpty) {
      cleaned.addAll(const [
        NarrationBeat(text: '这一页几乎是空白的。'),
        LineBeat(speaker: 'Lucy', emotion: 'gentle', text: '没关系，空白也是一种记录喵。'),
      ]);
    }
    if (cleaned.last is! ChoiceBeat) {
      cleaned.add(
        const ChoiceBeat(
          prompt: '今晚就到这里？',
          options: [ChoiceOption(id: 'close', text: '保存这一话')],
        ),
      );
    }
    return copyWith(beats: cleaned);
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'title': title,
    'routeHint': routeHint,
    'endingHint': endingHint,
    'background': background,
    'bgm': bgm,
    'beats': beats.map((b) => b.toJson()).toList(),
  };

  factory SceneScript.fromJson(Map<String, dynamic> json) {
    final rawBeats = json['beats'];
    final beats = <SceneBeat>[];
    if (rawBeats is List) {
      for (final item in rawBeats) {
        if (item is Map<String, dynamic>) {
          beats.add(SceneBeat.fromJson(item));
        } else if (item is Map) {
          beats.add(SceneBeat.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return SceneScript(
      date: (json['date'] ?? '').toString(),
      title: (json['title'] ?? '无题').toString(),
      routeHint: (json['routeHint'] ?? '').toString(),
      endingHint: (json['endingHint'] ?? 'none').toString(),
      background: (json['background'] ?? 'room_night').toString(),
      bgm: (json['bgm'] ?? 'soft_piano').toString(),
      beats: beats,
    ).ensuredPlayable();
  }
}

LucyEmotion parseEmotion(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'happy':
    case 'smile':
    case 'joy':
      return LucyEmotion.happy;
    case 'serious':
    case 'calm':
    case 'thinking':
      return LucyEmotion.serious;
    case 'troubled':
    case 'sad':
    case 'worried':
      return LucyEmotion.troubled;
    case 'faded':
    case 'ghost':
    case 'degrade':
      return LucyEmotion.faded;
    default:
      return LucyEmotion.gentle;
  }
}

SceneBackground parseBackground(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'room_night_rain':
    case 'rain':
      return SceneBackground.roomNightRain;
    case 'room_dusk':
    case 'dusk':
      return SceneBackground.roomDusk;
    case 'room_morning':
    case 'morning':
      return SceneBackground.roomMorning;
    case 'sky':
    case 'title':
      return SceneBackground.sky;
    case 'void':
    case 'voidbg':
      return SceneBackground.voidBg;
    default:
      return SceneBackground.roomNight;
  }
}
