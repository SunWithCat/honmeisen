import 'dart:async';

import '../data/models/save_models.dart';
import '../data/models/scene_script.dart';
import '../data/repositories/honmei_repository.dart';
import '../domain/fallback_script.dart';
import 'llm_client.dart';
import 'scene_agent.dart';

class GeneratedNight {
  const GeneratedNight({
    required this.script,
    required this.usedFallback,
    this.fallbackReason,
  });

  final SceneScript script;
  final bool usedFallback;

  /// 降级原因的人话；仅 [usedFallback] 为真且确有失败时才有值。
  final String? fallbackReason;
}

/// 先让 Agent 执笔；任何失败都落到可播的降级剧本，禁止白屏 Bad End。
class NightlyLoop {
  NightlyLoop({required HonmeiRepository repository, required SceneAgent agent})
    : _repository = repository,
      _agent = agent;

  final HonmeiRepository _repository;
  final SceneAgent _agent;

  /// 路线已由 addRoute 创建；这里只写第 0 话。
  Future<GeneratedNight> writePrologue({
    required LlmSettings settings,
    required String routeId,
    required String routeName,
    required String promise,
  }) async {
    return _generate(
      settings: settings,
      routeId: routeId,
      routeName: routeName,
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
    required String routeId,
    required String routeName,
    required String date,
    required String promise,
    required String diary,
    String? mood,
  }) async {
    await _repository.upsertDiary(
      routeId: routeId,
      date: date,
      body: diary,
      mood: mood,
    );
    await _repository.clearChoice(routeId, date);
    final recent = await _repository.recentSummaries(routeId);
    return _generate(
      settings: settings,
      routeId: routeId,
      routeName: routeName,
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
    required String routeId,
    required String routeName,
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
          routeName: routeName,
        );
        await _repository.upsertScript(script, routeId: routeId, isFallback: false);
        return GeneratedNight(script: script, usedFallback: false);
      } catch (e) {
        // 降级继续，不把异常扔给画面；但原因要说人话。
        final script = fallback();
        await _repository.upsertScript(script, routeId: routeId, isFallback: true);
        return GeneratedNight(
          script: script,
          usedFallback: true,
          fallbackReason: humanizeFailure(e),
        );
      }
    }
    final script = fallback();
    await _repository.upsertScript(script, routeId: routeId, isFallback: true);
    return GeneratedNight(script: script, usedFallback: true);
  }

  Future<GeneratedNight> writeRecap({
    required LlmSettings settings,
    required String routeId,
    required String routeName,
    required String promise,
    required int year,
  }) async {
    final date = SceneScript.recapDate(year);
    final months = await _repository.monthlySummaries(routeId, year);
    SceneScript fallback() =>
        FallbackScript.recap(year: year, promise: promise, months: months);
    if (settings.isConfigured) {
      try {
        final script = await _agent.generateRecap(
          settings: settings,
          date: date,
          promise: promise,
          months: months,
          routeName: routeName,
        );
        await _repository.upsertScript(script, routeId: routeId, isFallback: false);
        return GeneratedNight(script: script, usedFallback: false);
      } catch (e) {
        final script = fallback();
        await _repository.upsertScript(script, routeId: routeId, isFallback: true);
        return GeneratedNight(
          script: script,
          usedFallback: true,
          fallbackReason: humanizeFailure(e),
        );
      }
    }
    final script = fallback();
    await _repository.upsertScript(script, routeId: routeId, isFallback: true);
    return GeneratedNight(script: script, usedFallback: true);
  }
}

/// 把生成侧的异常收成一句人话；不外抛细节，也不装作无事发生。
String humanizeFailure(Object e) {
  if (e is TimeoutException) return '连接超时了';
  if (e is LlmException) return e.message;
  if (e is FormatException) return '模型回复的格式不对';
  return '生成失败了';
}
