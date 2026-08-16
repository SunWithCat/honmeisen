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
import 'promise_screen.dart';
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

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.save});

  final SaveSnapshot save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                builder: (_) => PlayerScreen(
                  script: save.todayScript!,
                  routeId: save.routeId,
                ),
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

    final chipRow = _RouteChipRow(save: save);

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
                    const SizedBox(height: 8),
                    chipRow,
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
                          const SizedBox(height: 8),
                          chipRow,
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

/// 路线切换 Chip 行：当前线选中，末尾「+」新建。
/// 长按任意线 Chip 弹出重命名 / 移除菜单。
class _RouteChipRow extends ConsumerWidget {
  const _RouteChipRow({required this.save});

  final SaveSnapshot save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final route in save.routes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onLongPress: () => _showManageMenu(context, ref, route),
                child: ChoiceChip(
                  label: Text(route.name),
                  selected: route.id == save.routeId,
                  selectedColor: HonmeiColors.sakura.withValues(alpha: 0.8),
                  labelStyle: TextStyle(
                    color: route.id == save.routeId
                        ? HonmeiColors.ink
                        : HonmeiColors.paper,
                    fontSize: 13,
                  ),
                  onSelected: route.id == save.routeId
                      ? null
                      : (_) => _switchTo(ref, route.id),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: const Icon(
                Icons.add,
                size: 16,
                color: HonmeiColors.paper,
              ),
              label: const Text('新线', style: TextStyle(fontSize: 13)),
              labelStyle: const TextStyle(color: HonmeiColors.paper),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PromiseScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _switchTo(WidgetRef ref, String routeId) async {
    await ref.read(saveProvider.notifier).switchRoute(routeId);
  }

  void _showManageMenu(
    BuildContext context,
    WidgetRef ref,
    RouteSummary route,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HonmeiColors.night,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('重命名这条线'),
              onTap: () {
                Navigator.pop(context);
                _rename(context, ref, route);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('移除这条线', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _remove(context, ref, route);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    RouteSummary route,
  ) async {
    final controller = TextEditingController(text: route.name);
    try {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('重命名路线'),
          content: TextField(
            controller: controller,
            maxLength: 12,
            autofocus: true,
            style: const TextStyle(color: HonmeiColors.ink),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                await ref
                    .read(repositoryProvider)
                    .renameRoute(routeId: route.id, name: name);
                await ref.read(saveProvider.notifier).refresh();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  void _remove(BuildContext context, WidgetRef ref, RouteSummary route) {
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: HonmeiColors.night,
        title: const Text('移除这条线', style: TextStyle(color: HonmeiColors.paper)),
        content: Text(
          '确定要移除「${route.name}」吗？\n\n'
          '这条线的全部日记、剧情和选项都会被删除，不可恢复。',
          style: TextStyle(color: HonmeiColors.paper),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消', style: TextStyle(color: HonmeiColors.moon)),
          ),
          TextButton(
            onPressed: () async {
              await ref.read(repositoryProvider).removeRoute(route.id);
              await ref.read(saveProvider.notifier).refresh();
              if (!context.mounted) return;
              Navigator.pop(context, true);
              final remaining = ref.read(saveProvider).value;
              if (remaining == null || !remaining.hasRoutes) {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
            child: const Text('移除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
