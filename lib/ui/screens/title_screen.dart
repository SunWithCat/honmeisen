import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/scene_script.dart';
import '../../domain/degradation.dart';
import '../../providers/providers.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../sprites/lucy_sprite.dart';
import '../widgets/menu_button.dart';
import 'home_screen.dart';
import 'promise_screen.dart';
import 'recall_screen.dart';
import 'settings_screen.dart';

class TitleScreen extends ConsumerWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(saveProvider);
    final degrade = save.maybeWhen(
      data: (s) => degradeAmount(s.degradation),
      orElse: () => 0.0,
    );
    final emotion = degrade > 0.6 ? LucyEmotion.faded : LucyEmotion.gentle;
    final compact = isCompact(context);

    void start() {
      final snapshot = save.asData?.value;
      final page = snapshot != null && snapshot.hasPromise
          ? const HomeScreen()
          : const PromiseScreen();
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    }

    final menu = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        MenuButton(label: '开始', expand: compact, onPressed: start),
        const SizedBox(height: 12),
        MenuButton(
          label: '回想',
          expand: compact,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RecallScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        MenuButton(
          label: '设置',
          expand: compact,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            );
          },
        ),
      ],
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '本命線',
          style: TextStyle(
            fontSize: compact ? 40 : 64,
            letterSpacing: compact ? 6 : 10,
            color: HonmeiColors.moon,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '把日常写成可玩的一话',
          style: TextStyle(
            color: HonmeiColors.paper.withValues(alpha: 0.78),
            letterSpacing: compact ? 2 : 3,
          ),
        ),
      ],
    );

    return Scaffold(
      body: SceneBackdrop(
        background: SceneBackground.sky,
        degrade: degrade,
        child: SafeArea(
          child: Padding(
            padding: pagePadding(context),
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.topCenter,
                                child: LucySprite(
                                  emotion: emotion,
                                  height: 200,
                                  opacity: 1 - degrade * 0.4,
                                ),
                              ),
                              titleBlock,
                              const SizedBox(height: 24),
                              menu,
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Lucy 只活在这份存档里',
                        style: TextStyle(
                          color: HonmeiColors.muted.withValues(alpha: 0.9),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Spacer(),
                            titleBlock,
                            const SizedBox(height: 36),
                            menu,
                            const Spacer(),
                            Text(
                              'Lucy 只活在这份存档里',
                              style: TextStyle(
                                color: HonmeiColors.muted.withValues(
                                  alpha: 0.9,
                                ),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      LucySprite(
                        emotion: emotion,
                        height: 460,
                        opacity: 1 - degrade * 0.4,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
