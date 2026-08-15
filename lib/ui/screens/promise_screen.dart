import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/scene_script.dart';
import '../../providers/providers.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../widgets/menu_button.dart';
import '../widgets/paper_card.dart';
import 'player_screen.dart';

class PromiseScreen extends ConsumerStatefulWidget {
  const PromiseScreen({super.key});

  @override
  ConsumerState<PromiseScreen> createState() => _PromiseScreenState();
}

class _PromiseScreenState extends ConsumerState<PromiseScreen> {
  final _controller = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = '先写下想抵达的 True End 喵');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final settings = await ref.read(settingsProvider.future);
      final night = await ref
          .read(nightlyLoopProvider)
          .writePrologue(settings: settings, promise: text);
      await ref.read(saveProvider.notifier).refresh();
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PlayerScreen(
            script: night.script,
            usedFallback: night.usedFallback,
            exitToHome: true,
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
                        '第 0 话',
                        style: TextStyle(
                          fontSize: 13,
                          letterSpacing: 2,
                          color: HonmeiColors.dusk,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '你想抵达的 True End 是什么？',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '这句话会一直留在存档里。之后每一天的选择，都会靠近或偏离它。',
                        style: TextStyle(
                          color: HonmeiColors.ink.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _controller,
                        maxLines: 4,
                        enabled: !_busy,
                        style: const TextStyle(color: HonmeiColors.ink),
                        decoration: const InputDecoration(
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
