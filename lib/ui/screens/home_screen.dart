import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/save_models.dart';
import '../../data/models/scene_script.dart';
import '../../domain/degradation.dart';
import '../../domain/ending.dart';
import '../../providers/providers.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../sprites/lucy_sprite.dart';
import '../widgets/menu_button.dart';
import '../widgets/paper_card.dart';
import 'diary_screen.dart';
import 'player_screen.dart';
import 'recall_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(saveProvider);
    return Scaffold(
      body: async.when(
        loading: () => const SceneBackdrop(
          background: SceneBackground.roomNight,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Center(child: Text('$e')),
        data: (save) => _HomeBody(save: save),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.save});

  final SaveSnapshot save;

  @override
  Widget build(BuildContext context) {
    final degrade = degradeAmount(save.degradation);
    final route =
        save.latestScript?.routeHint ?? save.prologue?.routeHint ?? '开局・尚未分叉';
    final todayTitle = save.todayScript?.title;
    final emotion = switch (save.degradation) {
      DegradationLevel.faded => LucyEmotion.faded,
      DegradationLevel.thinning => LucyEmotion.troubled,
      DegradationLevel.intact => LucyEmotion.gentle,
    };

    final compact = isCompact(context);
    final actions = <Widget>[
      if (save.todayScript == null)
        MenuButton(
          label: '写下今天',
          wide: !compact,
          expand: compact,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DiaryScreen()),
            );
          },
        )
      else ...[
        MenuButton(
          label: '再看一遍今日剧情',
          wide: !compact,
          expand: compact,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PlayerScreen(script: save.todayScript!),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        MenuButton(
          label: '改写今天',
          wide: !compact,
          expand: compact,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DiaryScreen()),
            );
          },
        ),
      ],
      const SizedBox(height: 10),
      MenuButton(
        label: '回想',
        wide: !compact,
        expand: compact,
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const RecallScreen()));
        },
      ),
      const SizedBox(height: 10),
      MenuButton(
        label: '回到标题',
        wide: !compact,
        expand: compact,
        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    ];

    final status = PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '约定的 True End',
            style: TextStyle(
              fontSize: 12,
              color: HonmeiColors.dusk,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(save.promise ?? '（尚未写下）'),
          const SizedBox(height: 14),
          Text('当前路线  $route'),
          const SizedBox(height: 6),
          Text('今日标题  ${todayTitle ?? '还没有写下今天'}'),
          const SizedBox(height: 6),
          Text('连续天数  ${save.streak}'),
          const SizedBox(height: 6),
          Text(_degradeCopy(save)),
          if (parseEndingHint(
            save.latestScript?.endingHint,
          ).homeCopy.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(parseEndingHint(save.latestScript?.endingHint).homeCopy),
          ],
        ],
      ),
    );

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          save.todayDate,
          style: const TextStyle(color: HonmeiColors.moon, letterSpacing: 2),
        ),
        const SizedBox(height: 8),
        Text(
          '本命線',
          style: TextStyle(
            fontSize: compact ? 26 : 32,
            color: HonmeiColors.paper,
          ),
        ),
      ],
    );

    final sprite = LucySprite(
      emotion: emotion,
      height: compact ? 200 : 420,
      opacity: 1 - degrade * 0.45,
    );

    return SceneBackdrop(
      background: save.degradation == DegradationLevel.faded
          ? SceneBackground.voidBg
          : SceneBackground.roomNight,
      degrade: degrade,
      child: SafeArea(
        child: Padding(
          padding: pagePadding(context),
          child: compact
              ? ListView(
                  children: [
                    Align(alignment: Alignment.topCenter, child: sprite),
                    header,
                    const SizedBox(height: 16),
                    status,
                    const SizedBox(height: 20),
                    ...actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          header,
                          const SizedBox(height: 16),
                          status,
                          const SizedBox(height: 20),
                          ...actions,
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    sprite,
                  ],
                ),
        ),
      ),
    );
  }

  String _degradeCopy(SaveSnapshot save) {
    return switch (save.degradation) {
      DegradationLevel.intact => '存档状态  完整',
      DegradationLevel.thinning => '存档状态  正在变薄（${save.daysSinceWrite} 天没写）',
      DegradationLevel.faded => '存档状态  数据劣化（${save.daysSinceWrite} 天没写）',
    };
  }
}
