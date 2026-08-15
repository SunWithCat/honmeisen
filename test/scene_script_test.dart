import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/models/scene_script.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/services/json_extract.dart';

void main() {
  test('能解析计划里的剧本契约', () {
    const raw = '''
{
  "date": "2026-08-15",
  "title": "雨停之后",
  "routeHint": "创作线・第3话",
  "endingHint": "none",
  "background": "room_night_rain",
  "bgm": "soft_piano",
  "beats": [
    { "type": "narration", "text": "雨停了，桌子上还摊着没画完的稿。" },
    { "type": "line", "speaker": "Lucy", "emotion": "gentle", "text": "主人今天没有逃掉呢。" },
    {
      "type": "choice",
      "prompt": "今晚要怎么过？",
      "options": [
        { "id": "continue", "text": "再画一小时" },
        { "id": "rest", "text": "先睡觉，稿子留给明天的自己" }
      ]
    }
  ]
}
''';
    final script = SceneScript.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    expect(script.title, '雨停之后');
    expect(script.beats.length, 3);
    expect(script.beats.last, isA<ChoiceBeat>());
    expect(parseBackground(script.background), SceneBackground.roomNightRain);
  });

  test('空剧本会被补成可播的一话', () {
    final script = const SceneScript(
      date: '2026-08-15',
      title: '空',
      routeHint: '',
      endingHint: 'none',
      background: 'room_night',
      bgm: 'none',
      beats: [],
    ).ensuredPlayable();
    expect(script.beats, isNotEmpty);
    expect(script.beats.last, isA<ChoiceBeat>());
  });

  test('能从 markdown 围栏里取出 JSON', () {
    const raw = '```json\n{"title":"雨停之后","ok":true}\n```';
    final extracted = extractJsonObject(raw);
    expect(jsonDecode(extracted)['title'], '雨停之后');
  });

  test('假剧本可被播放器契约接受', () {
    final demo = DemoScript.rainAfter();
    expect(demo.beats.last, isA<ChoiceBeat>());
    expect((demo.beats.last as ChoiceBeat).options, hasLength(2));
  });
}
