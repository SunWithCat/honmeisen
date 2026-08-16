import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/save_models.dart';
import '../data/repositories/honmei_repository.dart';
import '../services/llm_client.dart';
import '../services/nightly_loop.dart';
import '../services/scene_agent.dart';

final repositoryProvider = Provider<HonmeiRepository>((ref) {
  return HonmeiRepository();
});

final nightlyLoopProvider = Provider<NightlyLoop>((ref) {
  return NightlyLoop(
    repository: ref.watch(repositoryProvider),
    agent: SceneAgent(LlmClient()),
  );
});

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, LlmSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<LlmSettings> {
  @override
  Future<LlmSettings> build() {
    return ref.read(repositoryProvider).loadSettings();
  }

  Future<void> save(LlmSettings next) async {
    await ref.read(repositoryProvider).saveSettings(next);
    state = AsyncData(next);
  }

  Future<void> reload() async {
    state = AsyncData(await ref.read(repositoryProvider).loadSettings());
  }
}

final saveProvider = AsyncNotifierProvider<SaveNotifier, SaveSnapshot>(
  SaveNotifier.new,
);

class SaveNotifier extends AsyncNotifier<SaveSnapshot> {
  @override
  Future<SaveSnapshot> build() {
    return ref.read(repositoryProvider).loadSnapshot();
  }

  Future<void> refresh() async {
    state = AsyncData(await ref.read(repositoryProvider).loadSnapshot());
  }

  Future<void> switchRoute(String routeId) async {
    await ref.read(repositoryProvider).setActiveRoute(routeId);
    await refresh();
  }
}
