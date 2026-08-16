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

/// 新开一条线：起个名字，写下这条线想抵达的 True End。
class PromiseScreen extends ConsumerStatefulWidget {
  const PromiseScreen({super.key});

  @override
  ConsumerState<PromiseScreen> createState() => _PromiseScreenState();
}

class _PromiseScreenState extends ConsumerState<PromiseScreen> {
  final _nameController = TextEditingController();
  final _promiseController = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _promiseController.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    final name = _nameController.text.trim();
    final promise = _promiseController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '先给这条线起个名字喵');
      return;
    }
    if (promise.isEmpty) {
      setState(() => _error = '先写下想抵达的 True End 喵');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final settings = await ref.read(settingsProvider.future);
      final route = await ref
          .read(repositoryProvider)
          .addRoute(name: name, promise: promise);
      // 任务一旦启动就会把第 0 话收进存档；先不等了也只是画面离开。
      var failError = '';
      final task = ref
          .read(nightlyLoopProvider)
          .writePrologue(
            settings: settings,
            routeId: route.id,
            routeName: route.name,
            promise: route.promise,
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
              mode: WritingVeilMode.prologue,
              quote: promise,
              future: task,
            )
          : null;
      final night = await (veiled ?? task);
      await ref.read(saveProvider.notifier).refresh();
      if (!mounted) return;
      if (night == null) {
        if (failError.isNotEmpty) {
          setState(() => _error = failError);
          return;
        }
        // 先不等了：线已经建好，回首页；第 0 话写好后会收进存档。
        Navigator.of(context).pop();
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PlayerScreen(
            script: night.script,
            usedFallback: night.usedFallback,
            fallbackReason: night.fallbackReason,
            exitToHome: true,
            routeId: route.id,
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
        background: SceneBackground.roomNight,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: pagePadding(context),
                child: PaperCard(
                  scrollable: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '新开一条线',
                        style: TextStyle(
                          fontSize: 13,
                          letterSpacing: 2,
                          color: HonmeiColors.dusk,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '这条线想抵达的 True End 是什么？',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '每条线有自己的约定、日记和剧情。之后每一天，想为哪条线写一话都可以。',
                        style: TextStyle(
                          color: HonmeiColors.ink.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _nameController,
                        enabled: !_busy,
                        maxLength: 12,
                        style: const TextStyle(color: HonmeiColors.ink),
                        decoration: const InputDecoration(
                          labelText: '路线名',
                          hintText: '例如：创作线 / 养生线',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _promiseController,
                        maxLines: 4,
                        enabled: !_busy,
                        style: const TextStyle(color: HonmeiColors.ink),
                        decoration: const InputDecoration(
                          labelText: 'True End（约定）',
                          hintText: '例如：把同人志做完 / 把身体养回来',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (_busy)
                        const Text('正在写入第 0 话…')
                      else
                        MenuButtonRow(
                          children: [
                            (
                              label: '返回',
                              onPressed: () => Navigator.pop(context),
                            ),
                            (label: '写入存档', onPressed: _commit),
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
