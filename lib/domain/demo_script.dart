import '../data/models/scene_script.dart';

/// 固定假剧本，用来验证 ADV 播放器能走完全程。
abstract final class DemoScript {
  static SceneScript rainAfter() {
    return SceneScript.fromJson(const {
      'date': '2026-08-15',
      'title': '雨停之后',
      'routeHint': '创作线・第3话',
      'endingHint': 'none',
      'background': 'room_night_rain',
      'bgm': 'soft_piano',
      'beats': [
        {'type': 'narration', 'text': '雨停了，桌子上还摊着没画完的稿。'},
        {
          'type': 'line',
          'speaker': 'Lucy',
          'emotion': 'gentle',
          'text': '主人今天没有逃掉呢。',
        },
        {
          'type': 'choice',
          'prompt': '今晚要怎么过？',
          'options': [
            {'id': 'continue', 'text': '再画一小时'},
            {'id': 'rest', 'text': '先睡觉，稿子留给明天的自己'},
          ],
        },
      ],
    });
  }
}
