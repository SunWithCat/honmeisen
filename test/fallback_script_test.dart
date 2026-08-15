import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/models/scene_script.dart';
import 'package:honmeisen/domain/fallback_script.dart';

void main() {
  test('降级剧本必须可播，并收下日记原文', () {
    const diary = '雨停了，我把稿子收进抽屉。';
    final script = FallbackScript.forDiary(
      date: '2026-08-15',
      diary: diary,
      mood: '平静',
      promise: '把同人志做完',
    );
    expect(script.beats.last, isA<ChoiceBeat>());
    final texts = script.beats.whereType<NarrationBeat>().map((b) => b.text);
    expect(texts, contains(diary));
    expect(script.date, '2026-08-15');
  });

  test('第0话会引用约定原文', () {
    final script = FallbackScript.prologue(
      promise: '把身体养回来',
      now: DateTime(2026, 8, 15),
    );
    expect(script.isPrologue, isTrue);
    final joined = script.beats
        .map(
          (b) => switch (b) {
            NarrationBeat(:final text) => text,
            LineBeat(:final text) => text,
            ChoiceBeat() => '',
          },
        )
        .join();
    expect(joined, contains('把身体养回来'));
  });
}
