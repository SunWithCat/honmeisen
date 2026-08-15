import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/db/save_backend.dart';
import 'package:honmeisen/data/repositories/honmei_repository.dart';
import 'package:honmeisen/data/models/scene_script.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/domain/degradation.dart';

void main() {
  test('约定、日记、剧本和选项能写进同一份存档', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    await repo.savePromise('把同人志做完');
    await repo.upsertDiary(
      date: '2026-08-15',
      body: '雨停了，我把稿子收进抽屉。',
      mood: '平静',
    );
    await repo.upsertScript(DemoScript.rainAfter(), isFallback: false);
    await repo.recordChoice(
      date: '2026-08-15',
      optionId: 'rest',
      optionText: '先睡觉，稿子留给明天的自己',
    );

    final snapshot = await repo.loadSnapshot(now: DateTime(2026, 8, 15));
    expect(snapshot.promise, '把同人志做完');
    expect(snapshot.todayDiary?.body, contains('雨停了'));
    expect(snapshot.todayScript?.title, '雨停之后');
    expect(snapshot.scriptDates, contains('2026-08-15'));
    expect(snapshot.degradation, DegradationLevel.intact);

    final choice = await repo.choiceByDate('2026-08-15');
    expect(choice?.optionId, 'rest');
  });

  test('存档能导出再原样导入，乱文本会被拒绝', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    await repo.savePromise('把同人志做完');
    final raw = await repo.exportRaw();
    expect(raw, contains('把同人志做完'));

    final other = HonmeiRepository(MemorySaveBackend());
    await other.importRaw(raw);
    expect((await other.latestPromise()).text, '把同人志做完');

    await expectLater(other.importRaw('{"hello":1}'), throwsFormatException);
  });

  test('改写今天会作废当日选项，总集篇不进日历', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    await repo.upsertScript(DemoScript.rainAfter(), isFallback: false);
    await repo.recordChoice(
      date: '2026-08-15',
      optionId: 'rest',
      optionText: '先睡觉',
    );
    await repo.clearChoice('2026-08-15');
    expect(await repo.choiceByDate('2026-08-15'), isNull);

    await repo.upsertScript(
      DemoScript.rainAfter().copyWith(
        date: SceneScript.recapDate(2026),
        title: '2026・总集篇',
      ),
      isFallback: true,
    );
    final snapshot = await repo.loadSnapshot(now: DateTime(2026, 8, 15));
    expect(snapshot.scriptDates, contains('2026-08-15'));
    expect(snapshot.scriptDates, isNot(contains('recap-2026')));
    expect(snapshot.recapScript?.title, '2026・总集篇');

    final routes = await repo.scriptsByRoute();
    expect(routes.single.routeHint, '创作线・第3话');
  });
}
