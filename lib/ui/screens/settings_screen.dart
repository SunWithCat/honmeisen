import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/save_transfer.dart';
import '../../data/models/save_models.dart';
import '../../data/models/scene_script.dart';
import '../../providers/providers.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../widgets/menu_button.dart';
import '../widgets/paper_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _base;
  late final TextEditingController _key;
  late final TextEditingController _model;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _base = TextEditingController();
    _key = TextEditingController();
    _model = TextEditingController();
    _hydrate();
  }

  Future<void> _hydrate() async {
    final settings = await ref.read(settingsProvider.future);
    if (!mounted) return;
    _base.text = settings.apiBase;
    _key.text = settings.apiKey;
    _model.text = settings.model;
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _base.dispose();
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(settingsProvider.notifier)
        .save(
          LlmSettings(
            apiBase: _base.text.trim(),
            apiKey: _key.text,
            model: _model.text.trim(),
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('设置已写入本地存档')));
  }

  Future<void> _exportSave() async {
    try {
      final raw = await ref.read(repositoryProvider).exportRaw();
      await Clipboard.setData(ClipboardData(text: raw));
      final path = await tryWriteDocumentsBackup(raw);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(path == null ? '存档已复制到剪贴板' : '存档已复制，并写到 $path')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导出失败：$e')));
    }
  }

  Future<void> _importSave() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text?.trim() ?? '';
    if (raw.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('剪贴板是空的')));
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入会覆盖当前存档'),
        content: const Text('日记、剧本、约定和设置都会被剪贴板里的那份替换。确定继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('覆盖导入'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(repositoryProvider).importRaw(raw);
      await ref.read(saveProvider.notifier).refresh();
      await ref.read(settingsProvider.notifier).reload();
      final settings = await ref.read(settingsProvider.future);
      if (!mounted) return;
      _base.text = settings.apiBase;
      _key.text = settings.apiKey;
      _model.text = settings.model;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('存档已从剪贴板写入')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('导入失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackdrop(
        background: SceneBackground.voidBg,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: pagePadding(context),
                child: PaperCard(
                  scrollable: true,
                  child: _ready
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '设置',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '只保存 API Base、Key 和 Model。日记不会上传到除你填写的接口以外的地方。',
                              style: TextStyle(
                                color: HonmeiColors.ink.withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _base,
                              keyboardType: TextInputType.url,
                              autocorrect: false,
                              enableSuggestions: false,
                              style: const TextStyle(color: HonmeiColors.ink),
                              decoration: const InputDecoration(
                                labelText: 'API Base',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _key,
                              obscureText: true,
                              autocorrect: false,
                              enableSuggestions: false,
                              style: const TextStyle(color: HonmeiColors.ink),
                              decoration: const InputDecoration(
                                labelText: 'API Key',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _model,
                              autocorrect: false,
                              enableSuggestions: false,
                              style: const TextStyle(color: HonmeiColors.ink),
                              decoration: const InputDecoration(
                                labelText: 'Model',
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              '电脑和手机是两份存档。导出到剪贴板后，可在另一台机器导入。导入会覆盖。',
                              style: TextStyle(
                                color: HonmeiColors.ink.withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            MenuButtonRow(
                              children: [
                                (label: '导出存档', onPressed: _exportSave),
                                (label: '导入存档', onPressed: _importSave),
                              ],
                            ),
                            const SizedBox(height: 22),
                            MenuButtonRow(
                              children: [
                                (
                                  label: '返回',
                                  onPressed: () => Navigator.pop(context),
                                ),
                                (label: '保存', onPressed: _save),
                              ],
                            ),
                          ],
                        )
                      : const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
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
