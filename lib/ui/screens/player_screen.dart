import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/scene_script.dart';
import '../../domain/degradation.dart';
import '../../domain/ending.dart';
import '../../providers/providers.dart';
import '../player/adv_player.dart';
import 'home_screen.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({
    super.key,
    required this.script,
    this.usedFallback = false,
    this.fallbackReason,
    this.exitToHome = false,
    this.recall = false,
    this.routeId,
  });

  final SceneScript script;
  final bool usedFallback;

  /// 降级原因的人话；与 [usedFallback] 一起来自生成结果。
  final String? fallbackReason;
  final bool exitToHome;
  final bool recall;
  final String? routeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(saveProvider).asData?.value;
    final hint = parseEndingHint(script.endingHint);
    final degrade = playDegrade(
      calendar: save?.degradation ?? DegradationLevel.intact,
      hint: hint,
      consecutiveBad: save?.consecutiveBad ?? 0,
    );
    final fallbackBanner = switch (fallbackReason) {
      null || '' => '今晚改用降级剧本，原文已被收下',
      final reason => '今晚改用降级剧本（$reason），原文已被收下',
    };

    return Scaffold(
      body: AdvPlayer(
        script: script,
        degrade: degrade,
        banner: usedFallback ? fallbackBanner : hint.banner,
        onChoice: (option) async {
          if (!recall) {
            await ref
                .read(repositoryProvider)
                .recordChoice(
                  routeId: routeId ?? save!.routeId,
                  date: script.date,
                  optionId: option.id,
                  optionText: option.text,
                );
            await ref.read(saveProvider.notifier).refresh();
          }
          if (!context.mounted) return;
          if (exitToHome) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
              (route) => route.isFirst,
            );
          } else {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }
}
