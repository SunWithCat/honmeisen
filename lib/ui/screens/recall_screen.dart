import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/save_models.dart';
import '../../data/models/scene_script.dart';
import '../../domain/dates.dart';
import '../../providers/providers.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../widgets/menu_button.dart';
import '../widgets/paper_card.dart';
import 'player_screen.dart';

class RecallScreen extends ConsumerStatefulWidget {
  const RecallScreen({super.key});

  @override
  ConsumerState<RecallScreen> createState() => _RecallScreenState();
}

class _RecallScreenState extends ConsumerState<RecallScreen> {
  late DateTime _month;
  var _routes = true;
  var _busy = false;
  String? _error;
  List<RouteChapter> _chapters = const [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    final chapters = await ref.read(repositoryProvider).scriptsByRoute();
    if (!mounted) return;
    setState(() => _chapters = chapters);
  }

  Future<void> _open(SceneScript script) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(script: script, recall: true),
      ),
    );
  }

  Future<void> _writeRecap(SaveSnapshot snapshot) async {
    final promise = snapshot.promise?.trim() ?? '';
    if (promise.isEmpty) {
      setState(() => _error = '还没有约定');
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
          .writeRecap(
            settings: settings,
            promise: promise,
            year: snapshot.today.year,
          );
      await ref.read(saveProvider.notifier).refresh();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlayerScreen(
            script: night.script,
            usedFallback: night.usedFallback,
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
    final save = ref.watch(saveProvider);
    return Scaffold(
      body: SceneBackdrop(
        background: SceneBackground.sky,
        child: SafeArea(
          child: Padding(
            padding: pagePadding(context),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: PaperCard(
                  child: ListTileTheme(
                    data: ListTileThemeData(
                      textColor: HonmeiColors.ink,
                      iconColor: HonmeiColors.ink,
                      titleTextStyle: const TextStyle(
                        color: HonmeiColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      subtitleTextStyle: const TextStyle(
                        color: HonmeiColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    child: ExpansionTileTheme(
                      data: const ExpansionTileThemeData(
                        textColor: HonmeiColors.ink,
                        collapsedTextColor: HonmeiColors.ink,
                        iconColor: HonmeiColors.ink,
                        collapsedIconColor: HonmeiColors.ink,
                      ),
                      child: save.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Text('$e'),
                        data: (snapshot) => Column(
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '回想',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            MenuButtonRow(
                              children: [
                                (
                                  label: '路线',
                                  onPressed: () =>
                                      setState(() => _routes = true),
                                ),
                                (
                                  label: '日历',
                                  onPressed: () =>
                                      setState(() => _routes = false),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (snapshot.prologue != null)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('第0话・约定'),
                                subtitle: Text(snapshot.prologue!.title),
                                onTap: () => _open(snapshot.prologue!),
                              ),
                            if (snapshot.recapScript != null)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('${snapshot.today.year}・总集篇'),
                                subtitle: Text(snapshot.recapScript!.title),
                                onTap: () => _open(snapshot.recapScript!),
                              ),
                            if (_error != null)
                              Text(
                                _error!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            if (_busy)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text('正在生成总集篇…'),
                              )
                            else if (snapshot.scriptDates.length >= 3)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => _writeRecap(snapshot),
                                  child: Text(
                                    snapshot.recapScript == null
                                        ? '把这一年收成一话'
                                        : '重写今年总集篇',
                                  ),
                                ),
                              ),
                            if (_routes)
                              Expanded(
                                child: _RouteList(
                                  chapters: _chapters,
                                  onOpen: _open,
                                ),
                              )
                            else ...[
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _month = DateTime(
                                          _month.year,
                                          _month.month - 1,
                                        );
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.chevron_left,
                                      color: HonmeiColors.ink,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      DateFormat('yyyy年M月').format(_month),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _month = DateTime(
                                          _month.year,
                                          _month.month + 1,
                                        );
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.chevron_right,
                                      color: HonmeiColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                              Expanded(
                                child: _MonthGrid(
                                  month: _month,
                                  marked: snapshot.scriptDates,
                                  onSelect: (date) async {
                                    final script = await ref
                                        .read(repositoryProvider)
                                        .scriptByDate(date);
                                    if (script == null || !context.mounted) {
                                      return;
                                    }
                                    await _open(script);
                                  },
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            MenuButton(
                              label: '返回',
                              expand: true,
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _RouteList extends StatelessWidget {
  const _RouteList({required this.chapters, required this.onOpen});

  final List<RouteChapter> chapters;
  final ValueChanged<SceneScript> onOpen;

  @override
  Widget build(BuildContext context) {
    if (chapters.isEmpty) {
      return const Center(child: Text('还没有写下任何一话'));
    }
    return ListView(
      children: [
        for (final chapter in chapters)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(chapter.routeHint),
            subtitle: Text('${chapter.scripts.length} 话'),
            children: [
              for (final script in chapter.scripts.reversed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(script.title),
                  subtitle: Text(script.date),
                  onTap: () => onOpen(script),
                ),
            ],
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.marked,
    required this.onSelect,
  });

  final DateTime month;
  final Set<String> marked;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = first.weekday % 7;
    final cells = lead + days;
    return GridView.builder(
      itemCount: cells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1.25,
      ),
      itemBuilder: (context, index) {
        if (index < lead) return const SizedBox.shrink();
        final day = index - lead + 1;
        final date = formatDate(DateTime(month.year, month.month, day));
        final has = marked.contains(date);
        return InkWell(
          onTap: has ? () => onSelect(date) : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: has
                  ? HonmeiColors.sakura.withValues(alpha: 0.45)
                  : HonmeiColors.ink.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  color: has ? HonmeiColors.ink : HonmeiColors.muted,
                  fontWeight: has ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
