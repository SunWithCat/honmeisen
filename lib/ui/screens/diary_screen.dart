import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/scene_script.dart';
import '../../providers/providers.dart';
import '../../services/nightly_loop.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../widgets/menu_button.dart';
import '../widgets/paper_card.dart';
import '../widgets/writing_veil.dart';
import 'player_screen.dart';

const _moods = ['平静', '疲惫', '安心', '失落', '期待'];

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final _controller = TextEditingController();
  String? _mood;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hydrate();
  }

  Future<void> _hydrate() async {
    final save = await ref.read(saveProvider.future);
    if (!mounted) return;
    _controller.text = save.todayDiary?.body ?? '';
    setState(() => _mood = save.todayDiary?.mood);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final save = await ref.read(saveProvider.future);
    final promise = save.promise?.trim() ?? '';
    if (!save.hasRoutes || promise.isEmpty) {
      setState(() => _error = '还没有约定，先回到标题写下 True End');
      return;
    }
    final diary = _controller.text.trim();
    if (diary.isEmpty) {
      setState(() => _error = '先写下今天发生了什么');
      return;
    }
    if (save.todayScript != null) {
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('改写今天'),
          content: const Text('会覆盖今日剧本，并作废今天已经选过的选项。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('覆盖'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final settings = await ref.read(settingsProvider.future);
      // 任务一旦启动，今晚一话写好就会收进存档；先不等了也只是画面离开。
      var failError = '';
      final task = ref
          .read(nightlyLoopProvider)
          .writeToday(
            settings: settings,
            routeId: save.routeId,
            routeName: save.routeName,
            date: save.todayDate,
            promise: promise,
            diary: diary,
            mood: _mood,
          )
          .then<GeneratedNight?>(
            (night) => night,
            onError: (Object e) {
              failError = e.toString();
              return null;
            },
          );
      if (!mounted) return;
      final veiled = settings.isConfigured
          ? showWritingVeil(
              context,
              mode: WritingVeilMode.diary,
              future: task,
            )
          : null;
      final night = await (veiled ?? task);
      await ref.read(saveProvider.notifier).refresh();
      if (!mounted) return;
      if (night == null) {
        if (failError.isNotEmpty) {
          setState(() => _error = failError);
        }
        // 先不等了：留在表单，今晚一话写好后会收进存档。
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PlayerScreen(
            script: night.script,
            usedFallback: night.usedFallback,
            fallbackReason: night.fallbackReason,
            exitToHome: true,
            routeId: save.routeId,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackdrop(
        background: SceneBackground.roomDusk,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: pagePadding(context),
                child: PaperCard(
                  scrollable: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '写下今天',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '几句就够。Lucy 会把它收成今晚的一话。',
                        style: TextStyle(
                          color: HonmeiColors.ink.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _controller,
                        maxLines: isCompact(context) ? 5 : 7,
                        enabled: !_busy,
                        style: const TextStyle(color: HonmeiColors.ink),
                        decoration: const InputDecoration(hintText: '今天发生了什么…'),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final mood in _moods)
                            ChoiceChip(
                              label: Text(mood),
                              selected: _mood == mood,
                              onSelected: _busy
                                  ? null
                                  : (selected) {
                                      setState(
                                        () => _mood = selected ? mood : null,
                                      );
                                    },
                            ),
                        ],
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (_busy)
                        const Text('正在生成今日剧情…')
                      else
                        MenuButtonRow(
                          children: [
                            (
                              label: '返回',
                              onPressed: () => Navigator.pop(context),
                            ),
                            (label: '生成今日剧情', onPressed: _generate),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
