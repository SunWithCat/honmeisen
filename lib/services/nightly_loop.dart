import '../data/models/save_models.dart';
import '../data/models/scene_script.dart';
import '../data/repositories/honmei_repository.dart';
import '../domain/fallback_script.dart';
import 'scene_agent.dart';

class GeneratedNight {
  const GeneratedNight({required this.script, required this.usedFallback});

  final SceneScript script;
  final bool usedFallback;
}

/// 先让 Agent 执笔；任何失败都落到可播的降级剧本，禁止白屏 Bad End。
class NightlyLoop {
  NightlyLoop({required HonmeiRepository repository, required SceneAgent agent})
    : _repository = repository,
      _agent = agent;

  final HonmeiRepository _repository;
  final SceneAgent _agent;

  Future<GeneratedNight> writePrologue({
    required LlmSettings settings,
    required String promise,
  }) async {
    await _repository.savePromise(promise);
    return _generate(
      settings: settings,
      date: SceneScript.prologueDate,
      promise: promise,
      diary: promise,
      mood: null,
      prologue: true,
      fallback: () =>
          FallbackScript.prologue(promise: promise, now: DateTime.now()),
    );
  }

  Future<GeneratedNight> writeToday({
    required LlmSettings settings,
    required String date,
    required String promise,
    required String diary,
    String? mood,
  }) async {
    await _repository.upsertDiary(date: date, body: diary, mood: mood);
    await _repository.clearChoice(date);
    final recent = await _repository.recentSummaries();
    return _generate(
      settings: settings,
      date: date,
      promise: promise,
      diary: diary,
      mood: mood,
      prologue: false,
      recent: recent,
      fallback: () => FallbackScript.forDiary(
        date: date,
        diary: diary,
        mood: mood,
        promise: promise,
      ),
    );
  }

  Future<GeneratedNight> _generate({
    required LlmSettings settings,
    required String date,
    required String promise,
    required String diary,
    required String? mood,
    required bool prologue,
    required SceneScript Function() fallback,
    List<DaySummary> recent = const [],
  }) async {
    if (settings.isConfigured) {
      try {
        final script = await _agent.generate(
          settings: settings,
          date: date,
          promise: promise,
          recent: recent,
          diary: diary,
          mood: mood,
          prologue: prologue,
        );
        await _repository.upsertScript(script, isFallback: false);
        return GeneratedNight(script: script, usedFallback: false);
      } catch (_) {
        // 降级继续，不把异常扔给画面。
      }
    }
    final script = fallback();
    await _repository.upsertScript(script, isFallback: true);
    return GeneratedNight(script: script, usedFallback: true);
  }

  Future<GeneratedNight> writeRecap({
    required LlmSettings settings,
    required String promise,
    required int year,
  }) async {
    final date = SceneScript.recapDate(year);
    final months = await _repository.monthlySummaries(year);
    SceneScript fallback() =>
        FallbackScript.recap(year: year, promise: promise, months: months);
    if (settings.isConfigured) {
      try {
        final script = await _agent.generateRecap(
          settings: settings,
          date: date,
          promise: promise,
          months: months,
        );
        await _repository.upsertScript(script, isFallback: false);
        return GeneratedNight(script: script, usedFallback: false);
      } catch (_) {}
    }
    final script = fallback();
    await _repository.upsertScript(script, isFallback: true);
    return GeneratedNight(script: script, usedFallback: true);
  }
}
