import 'dart:convert';

import '../data/models/save_models.dart';
import '../data/models/scene_script.dart';
import 'json_extract.dart';
import 'llm_client.dart';

/// SceneAgent 只负责把「约定 + 近况 + 今日」写成可播剧本。
/// 路线名交给模型自己解读，应用层绝不做关键词分流。
class SceneAgent {
  SceneAgent(this._client);

  final LlmClient _client;

  static const systemPrompt = '''
你是「本命線」的剧情执笔。这不是恋爱模拟，也不是冒险游戏。
Lucy 是存档里的观察者：白发金眼的猫娘，语气克制、温暖，偶尔用「喵」和「主人」。
她会读这一天的记录，用双视角写成可玩的一话：旁白冷静，Lucy 的台词带温度。

只输出一个 JSON 对象，不要 markdown，不要解释。结构必须是：
{
  "date": "yyyy-MM-dd 或 prologue",
  "title": "短标题",
  "routeHint": "一句话路线名。这是你对整段生活的解读，不是标签匹配。",
  "endingHint": "none 或 approaching 或 normal 或 bad 或 true",
  "background": "room_night 或 room_night_rain 或 room_dusk 或 room_morning 或 sky 或 void",
  "bgm": "英文短名",
  "beats": [
    {"type":"narration","text":"..."},
    {"type":"line","speaker":"Lucy","emotion":"gentle","text":"..."},
    {"type":"choice","prompt":"...","options":[{"id":"...","text":"..."}]}
  ]
}

约束：
- 3 到 8 个 beat，最后必须是 choice，选项只能 1 个或 2 个。
- emotion 只能是 gentle、happy、serious、troubled、faded。
- 风格温暖、克制，像 Key 社日常。禁止无敌穿越腔、喊叫、过度煽情、说教。
- 不要发明用户没写过的具体事实。可以写气氛、光线、心情和 Lucy 的感受。
- routeHint 与 endingHint 是你的解读，应用层会原样展示。
''';

  Future<SceneScript> generate({
    required LlmSettings settings,
    required String date,
    required String promise,
    required List<DaySummary> recent,
    required String diary,
    String? mood,
    required bool prologue,
    String? routeName,
  }) async {
    final user = _userPrompt(
      date: date,
      promise: promise,
      recent: recent,
      diary: diary,
      mood: mood,
      prologue: prologue,
      routeName: routeName,
    );
    final raw = await _client.complete(
      settings: settings,
      system: systemPrompt,
      user: user,
    );
    final json = jsonDecode(extractJsonObject(raw));
    if (json is! Map) {
      throw const FormatException('剧本根节点不是对象');
    }
    return SceneScript.fromJson(
      Map<String, dynamic>.from(json),
    ).copyWith(date: date).ensuredPlayable();
  }

  String _userPrompt({
    required String date,
    required String promise,
    required List<DaySummary> recent,
    required String diary,
    String? mood,
    required bool prologue,
    String? routeName,
  }) {
    final buffer = StringBuffer()
      ..writeln('约定的 True End：$promise')
      ..writeln('今日日期：$date')
      ..writeln(prologue ? '这是第 0 话，用户刚刚写下约定。' : '这是今晚的一话。');
    if (routeName != null && routeName.trim().isNotEmpty) {
      buffer.writeln('这条线叫「${routeName.trim()}」，是用户自己起的名字。');
    }
    if (mood != null && mood.trim().isNotEmpty) {
      buffer.writeln('用户自己选的心情：$mood');
    }
    if (recent.isNotEmpty) {
      buffer.writeln('你上次写下的路线：${recent.first.routeHint ?? '无'}');
      buffer.writeln('你上次写下的 End：${recent.first.endingHint ?? 'none'}');
      buffer.writeln('近几天摘要（请整体理解，不要做关键词匹配）：');
      for (final day in recent) {
        buffer.writeln(
          '- ${day.date} 标题:${day.title ?? '无'} 路线:${day.routeHint ?? '无'} End:${day.endingHint ?? '无'} 选择:${day.choiceText ?? '无'} 摘录:${day.diaryExcerpt ?? '无'}',
        );
      }
    }
    buffer
      ..writeln('今日正文：')
      ..writeln(diary.trim().isEmpty ? '（空白）' : diary.trim());
    return buffer.toString();
  }

  static const recapSystemPrompt = '''
你是「本命線」的剧情执笔，现在写的是总集篇，不是某一天。
Lucy 仍是存档观察者。根据约定和各月一句摘要，收成可玩的一话。

只输出一个 JSON 对象，不要 markdown，不要解释。结构必须与日常剧本相同：
date、title、routeHint、endingHint、background、bgm、beats。
最后必须是 choice，选项 1 个或 2 个。
不要发明摘要里没出现过的具体事实。可以写气氛、光线、心情和 Lucy 的感受。
routeHint 与 endingHint 是你对这一年的解读，不是标签匹配。
''';

  Future<SceneScript> generateRecap({
    required LlmSettings settings,
    required String date,
    required String promise,
    required List<MonthSummary> months,
    String? routeName,
  }) async {
    final buffer = StringBuffer()
      ..writeln('约定的 True End：$promise')
      ..writeln('总集篇日期键：$date');
    if (routeName != null && routeName.trim().isNotEmpty) {
      buffer.writeln('这条线叫「${routeName.trim()}」，是用户自己起的名字。');
    }
    buffer.writeln('各月摘要（请整体理解，不要做关键词匹配）：');
    if (months.isEmpty) {
      buffer.writeln('（还没有足够的月份）');
    } else {
      for (final month in months) {
        buffer.writeln(
          '- ${month.month} 标题:${month.title ?? '无'} 路线:${month.routeHint ?? '无'} 摘录:${month.excerpt ?? '无'}',
        );
      }
    }
    final raw = await _client.complete(
      settings: settings,
      system: recapSystemPrompt,
      user: buffer.toString(),
    );
    final json = jsonDecode(extractJsonObject(raw));
    if (json is! Map) {
      throw const FormatException('剧本根节点不是对象');
    }
    return SceneScript.fromJson(
      Map<String, dynamic>.from(json),
    ).copyWith(date: date).ensuredPlayable();
  }
}
