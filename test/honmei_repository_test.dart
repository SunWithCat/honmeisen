import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/db/save_backend.dart';
import 'package:honmeisen/data/repositories/honmei_repository.dart';
import 'package:honmeisen/data/models/scene_script.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/domain/degradation.dart';

void main() {
  test('约定、日记、剧本和选项能写进同一条线', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final route =
        await repo.addRoute(name: '创作线', promise: '把同人志做完');
    await repo.upsertDiary(
      routeId: route.id,
      date: '2026-08-15',
      body: '雨停了，我把稿子收进抽屉。',
      mood: '平静',
    );
    await repo.upsertScript(
      DemoScript.rainAfter(),
      routeId: route.id,
      isFallback: false,
    );
    await repo.recordChoice(
      routeId: route.id,
      date: '2026-08-15',
      optionId: 'rest',
      optionText: '先睡觉，稿子留给明天的自己',
    );

    final snapshot =
        await repo.loadSnapshot(now: DateTime(2026, 8, 15));
    expect(snapshot.hasRoutes, isTrue);
    expect(snapshot.routeId, route.id);
    expect(snapshot.promise, '把同人志做完');
    expect(snapshot.todayDiary?.body, contains('雨停了'));
    expect(snapshot.todayScript?.title, '雨停之后');
    expect(snapshot.scriptDates, contains('2026-08-15'));
    expect(snapshot.degradation, DegradationLevel.intact);

    final choice =
        await repo.choiceByDate(route.id, '2026-08-15');
    expect(choice?.optionId, 'rest');
  });

  test('存档能导出再原样导入，乱文本会被拒绝', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    await repo.addRoute(name: '创作线', promise: '把同人志做完');
    final raw = await repo.exportRaw();
    expect(raw, contains('把同人志做完'));

    final other = HonmeiRepository(MemorySaveBackend());
    await other.importRaw(raw);
    final routes = await other.routes();
    expect(routes, hasLength(1));
    expect(routes.first.name, '创作线');
    expect(routes.first.promise, '把同人志做完');

    await expectLater(other.importRaw('{"hello":1}'), throwsFormatException);
  });

  test('改写今天会作废当日选项，总集篇不进日历', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final route =
        await repo.addRoute(name: '创作线', promise: '把同人志做完');
    await repo.upsertScript(
      DemoScript.rainAfter(),
      routeId: route.id,
      isFallback: false,
    );
    await repo.recordChoice(
      routeId: route.id,
      date: '2026-08-15',
      optionId: 'rest',
      optionText: '先睡觉',
    );
    await repo.clearChoice(route.id, '2026-08-15');
    expect(
      await repo.choiceByDate(route.id, '2026-08-15'),
      isNull,
    );

    await repo.upsertScript(
      DemoScript.rainAfter().copyWith(
        date: SceneScript.recapDate(2026),
        title: '2026・总集篇',
      ),
      routeId: route.id,
      isFallback: true,
    );
    final snapshot =
        await repo.loadSnapshot(now: DateTime(2026, 8, 15));
    expect(snapshot.scriptDates, contains('2026-08-15'));
    expect(snapshot.scriptDates, isNot(contains('recap-2026')));
    expect(snapshot.recapScript?.title, '2026・总集篇');
  });

  test('旧格式存档自动迁移为 v2 单线', () async {
    final backend = MemorySaveBackend();
    await backend.write(jsonEncode({
      'promise': {'text': '把身体养回来', 'createdAt': '2026-07-01T00:00:00.000'},
      'diaries': {
        '2026-08-10': {
          'date': '2026-08-10',
          'body': '早起跑步了',
          'createdAt': '2026-08-10T12:00:00.000',
        },
      },
      'scripts': {
        'prologue': DemoScript.rainAfter().copyWith(date: 'prologue').toJson(),
      },
      'choices': {},
      'settings': {'apiBase': 'https://api.example.com', 'apiKey': 'sk-test'},
    }));

    final repo = HonmeiRepository(backend);
    final snapshot =
        await repo.loadSnapshot(now: DateTime(2026, 8, 15));

    expect(snapshot.hasRoutes, isTrue);
    expect(snapshot.routeId, 'main');
    expect(snapshot.routeName, '本命線');
    expect(snapshot.promise, '把身体养回来');
    // 旧档日记在 08-10；今天（08-15）没写，todayDiary 为空才是对的。
    expect(snapshot.todayDiary, isNull);
    expect(
      (await repo.diaryByDate('main', '2026-08-10'))?.body,
      '早起跑步了',
    );

    final routes = await repo.routes();
    expect(routes, hasLength(1));
    expect(routes.first.id, 'main');
    expect(routes.first.name, '本命線');

    // 导出后格式是 v2
    final raw = await repo.exportRaw();
    final decoded = jsonDecode(raw);
    expect(decoded['version'], 2);
    expect(decoded['activeRoute'], 'main');
    expect((decoded['routes'] as Map).containsKey('main'), isTrue);
  });

  test('路线 CRUD：新增、切换、重命名、删除', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final r1 = await repo.addRoute(name: '创作线', promise: '把同人志做完');
    final r2 = await repo.addRoute(name: '养生线', promise: '把身体养回来');

    // addRoute 自动设为新线为当前线
    expect(await repo.activeRouteId(), r2.id);

    await repo.setActiveRoute(r1.id);
    expect(await repo.activeRouteId(), r1.id);

    await repo.renameRoute(routeId: r1.id, name: '主线');
    final routes = await repo.routes();
    expect(routes.firstWhere((r) => r.id == r1.id).name, '主线');

    // 删除非当前线
    await repo.removeRoute(r2.id);
    expect(await repo.routes(), hasLength(1));
    expect(await repo.activeRouteId(), r1.id);

    // 新增一条再删当前线 → 自动切到最早
    final r3 = await repo.addRoute(name: '学习线', promise: '考试通过');
    // r3 现在是当前线（addRoute 设的），r1 更早
    await repo.removeRoute(r3.id);
    expect(await repo.activeRouteId(), r1.id);
  });

  test('writtenDates 跨线合并', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final r1 = await repo.addRoute(name: 'A', promise: 'a');
    final r2 = await repo.addRoute(name: 'B', promise: 'b');

    await repo.upsertScript(
      DemoScript.rainAfter(),
      routeId: r1.id,
      isFallback: false,
    );
    await repo.upsertScript(
      DemoScript.rainAfter().copyWith(date: '2026-08-20', title: 'X'),
      routeId: r2.id,
      isFallback: false,
    );

    final written = await repo.writtenDates();
    expect(written, contains('2026-08-15'));
    expect(written, contains('2026-08-20'));
  });
}
