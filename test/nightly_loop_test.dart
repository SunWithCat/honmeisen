import 'package:flutter_test/flutter_test.dart';
import 'package:honmeisen/data/db/save_backend.dart';
import 'package:honmeisen/data/models/save_models.dart';
import 'package:honmeisen/data/models/scene_script.dart';
import 'package:honmeisen/data/repositories/honmei_repository.dart';
import 'package:honmeisen/services/llm_client.dart';
import 'package:honmeisen/services/nightly_loop.dart';
import 'package:honmeisen/domain/demo_script.dart';
import 'package:honmeisen/services/scene_agent.dart';

void main() {
  test('没有 API Key 时必须落到可播的降级剧本', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final route = await repo.addRoute(
      name: '创作线',
      promise: '把同人志做完',
    );
    final loop = NightlyLoop(repository: repo, agent: SceneAgent(LlmClient()));
    final night = await loop.writeToday(
      settings: const LlmSettings(),
      routeId: route.id,
      routeName: route.name,
      date: '2026-08-15',
      promise: '把同人志做完',
      diary: '今天画了一页',
    );
    expect(night.usedFallback, isTrue);
    expect(night.script.beats.last, isA<ChoiceBeat>());
    expect(await repo.scriptByDate(route.id, '2026-08-15'), isNotNull);
    expect((await repo.diaryByDate(route.id, '2026-08-15'))?.body, '今天画了一页');
  });

  test('Agent 能把围栏 JSON 收成可播剧本', () async {
    final agent = SceneAgent(_ScriptLlm());
    final script = await agent.generate(
      settings: const LlmSettings(apiKey: 'test'),
      date: '2026-08-15',
      promise: '把同人志做完',
      recent: const [],
      diary: '雨停了',
      prologue: false,
    );
    expect(script.date, '2026-08-15');
    expect(script.title, '雨停之后');
    expect(script.beats.last, isA<ChoiceBeat>());
  });

  test('Agent 能把各月摘要收成总集篇', () async {
    final agent = SceneAgent(_ScriptLlm());
    final script = await agent.generateRecap(
      settings: const LlmSettings(apiKey: 'test'),
      date: 'recap-2026',
      promise: '把同人志做完',
      months: const [
        MonthSummary(month: '2026-08', title: '雨停之后', routeHint: '创作线'),
      ],
    );
    expect(script.date, 'recap-2026');
    expect(script.beats.last, isA<ChoiceBeat>());
  });

  test('总集篇没有 Key 时也要能播', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final route = await repo.addRoute(
      name: '创作线',
      promise: '把同人志做完',
    );
    await repo.upsertScript(
      DemoScript.rainAfter(),
      routeId: route.id,
      isFallback: false,
    );
    final loop = NightlyLoop(repository: repo, agent: SceneAgent(LlmClient()));
    final night = await loop.writeRecap(
      settings: const LlmSettings(),
      routeId: route.id,
      routeName: route.name,
      promise: '把同人志做完',
      year: 2026,
    );
    expect(night.usedFallback, isTrue);
    expect(night.script.date, 'recap-2026');
    expect(night.script.beats.last, isA<ChoiceBeat>());
    expect(await repo.scriptByDate(route.id, 'recap-2026'), isNotNull);
  });

  test('生成失败时降级原因要说人话，成功与无 Key 不带原因', () async {
    final repo = HonmeiRepository(MemorySaveBackend());
    final route = await repo.addRoute(
      name: '创作线',
      promise: '把同人志做完',
    );

    Future<GeneratedNight> write(LlmClient client, LlmSettings settings) {
      final loop = NightlyLoop(repository: repo, agent: SceneAgent(client));
      return loop.writeToday(
        settings: settings,
        routeId: route.id,
        routeName: route.name,
        date: '2026-08-15',
        promise: '把同人志做完',
        diary: '今天画了一页',
      );
    }

    final crashed = await write(
      _CrashLlm(),
      const LlmSettings(apiKey: 'test'),
    );
    expect(crashed.usedFallback, isTrue);
    expect(crashed.fallbackReason, 'HTTP 500: boom');

    final ok = await write(_ScriptLlm(), const LlmSettings(apiKey: 'test'));
    expect(ok.usedFallback, isFalse);
    expect(ok.fallbackReason, isNull);

    final noKey = await write(_CrashLlm(), const LlmSettings());
    expect(noKey.usedFallback, isTrue);
    expect(noKey.fallbackReason, isNull);
  });
}

class _CrashLlm extends LlmClient {
  @override
  Future<String> complete({
    required LlmSettings settings,
    required String system,
    required String user,
  }) async {
    throw LlmException('HTTP 500: boom');
  }
}

class _ScriptLlm extends LlmClient {
  @override
  Future<String> complete({
    required LlmSettings settings,
    required String system,
    required String user,
  }) async {
    return '''
```json
{
  "date": "ignore-me",
  "title": "雨停之后",
  "routeHint": "创作线・第3话",
  "endingHint": "none",
  "background": "room_night_rain",
  "bgm": "soft_piano",
  "beats": [
    {"type":"narration","text":"雨停了。"},
    {"type":"line","speaker":"Lucy","emotion":"gentle","text":"我看见了。"},
    {"type":"choice","prompt":"今晚？","options":[{"id":"close","text":"保存这一话"}]}
  ]
}
```
''';
  }
}
