import '../data/models/save_models.dart';
import '../data/models/scene_script.dart';

/// 生成失败时的可玩降级剧本。
/// 把日记原文收进旁白，不猜测路线，也不做关键词分流。
abstract final class FallbackScript {
  static SceneScript prologue({
    required String promise,
    required DateTime now,
  }) {
    return SceneScript(
      date: SceneScript.prologueDate,
      title: '第0话・约定',
      routeHint: '开局・尚未分叉',
      endingHint: 'none',
      background: 'room_night',
      bgm: 'soft_piano',
      beats: [
        const NarrationBeat(text: '空白的存档被轻轻打开。窗外没有风，只有桌灯。'),
        const LineBeat(
          speaker: 'Lucy',
          emotion: 'gentle',
          text: 'Ciallo～我是 Lucy。从今晚起，我只活在这份存档里喵。',
        ),
        NarrationBeat(text: '你写下了想抵达的 True End：\n「$promise」'),
        const LineBeat(
          speaker: 'Lucy',
          emotion: 'serious',
          text: '我不会催你。只要你还愿意写下一天，我就还在。',
        ),
        const ChoiceBeat(
          prompt: '要开始这条本命線吗？',
          options: [
            ChoiceOption(id: 'begin', text: '那就这样开始吧'),
            ChoiceOption(id: 'reread', text: '再读一遍约定'),
          ],
        ),
      ],
    ).ensuredPlayable();
  }

  static SceneScript forDiary({
    required String date,
    required String diary,
    String? mood,
    required String promise,
  }) {
    final excerpt = diary.trim().isEmpty ? '（今天只留下了空白。）' : diary.trim();
    final moodLine = (mood == null || mood.isEmpty) ? '' : '心情被轻轻注记为「$mood」。';
    return SceneScript(
      date: date,
      title: '未命名的一话',
      routeHint: '记录被收下了',
      endingHint: 'none',
      background: 'room_night',
      bgm: 'quiet_room',
      beats: [
        NarrationBeat(text: excerpt),
        if (moodLine.isNotEmpty) NarrationBeat(text: moodLine),
        LineBeat(
          speaker: 'Lucy',
          emotion: 'gentle',
          text: '今晚的生成没有抵达 True End，所以我把原文原样收进存档了。约定还在：「$promise」',
        ),
        const ChoiceBeat(
          prompt: '这一页就这样保存？',
          options: [
            ChoiceOption(id: 'close', text: '保存这一话'),
            ChoiceOption(id: 'keep', text: '再看一遍今天的字'),
          ],
        ),
      ],
    ).ensuredPlayable();
  }

  static SceneScript recap({
    required int year,
    required String promise,
    required List<MonthSummary> months,
  }) {
    final lines = months.isEmpty
        ? '这一年几乎还是空白。'
        : months
              .map(
                (m) =>
                    '${m.month} ${m.title ?? '无题'} / ${m.routeHint ?? '尚未分叉'}',
              )
              .join('\n');
    return SceneScript(
      date: SceneScript.recapDate(year),
      title: '$year・总集篇',
      routeHint: '总集・$year',
      endingHint: 'none',
      background: 'sky',
      bgm: 'soft_piano',
      beats: [
        NarrationBeat(text: '约定还在：「$promise」'),
        NarrationBeat(text: lines),
        const LineBeat(
          speaker: 'Lucy',
          emotion: 'gentle',
          text: '今晚先把这一年原样收进存档。以后再请模型读一遍也来得及喵。',
        ),
        const ChoiceBeat(
          prompt: '这一年就先这样保存？',
          options: [ChoiceOption(id: 'close', text: '保存总集篇')],
        ),
      ],
    ).ensuredPlayable();
  }
}
