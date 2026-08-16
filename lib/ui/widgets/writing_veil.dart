import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/scene_script.dart';
import '../../services/nightly_loop.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../sprites/lucy_sprite.dart';
import 'typewriter.dart';

/// 执笔的三个场景：标签给人看，背景延续各自来源屏，衔接无缝。
enum WritingVeilMode {
  prologue('第 0 话', SceneBackground.roomNight),
  diary('今晚一话', SceneBackground.roomDusk),
  recap('总集篇', SceneBackground.sky);

  const WritingVeilMode(this.label, this.background);
  final String label;
  final SceneBackground background;
}

/// 执笔幕：生成等待的全屏演出。Lucy 读了约定，正在为这一话执笔。
///
/// 「先不等了」是软取消——[future] 一旦启动，写好的话仍会收进存档，
/// 只是画面不再等待。未配置模型时调用方应跳过执笔幕直接进播放器。
class WritingVeil extends StatefulWidget {
  const WritingVeil({
    super.key,
    required this.mode,
    required this.future,
    this.quote,
  });

  final WritingVeilMode mode;

  /// 约定引文，prologue 独白的第一句会引用它。
  final String? quote;

  /// 生成任务；null 结果（吞错后的约定）会直接收幕。
  final Future<GeneratedNight?> future;

  @override
  State<WritingVeil> createState() => _WritingVeilState();
}

class _WritingVeilState extends State<WritingVeil>
    with TickerProviderStateMixin {
  late final TypewriterController _tw = TypewriterController(onDone: _onTyped);
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);
  late final AnimationController _ink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  Timer? _secondTimer;
  Timer? _holdTimer;
  int _seconds = 0;
  int _storyIndex = 0;
  int _sootheIndex = 0;
  late final List<String> _story = _storyLines();
  var _hold = const Duration(milliseconds: 1600);
  var _finished = false;

  @override
  void initState() {
    super.initState();
    _tw.addListener(() {
      if (mounted) setState(() {});
    });
    _secondTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_finished) setState(() => _seconds += 1);
    });
    widget.future.then(_finish).catchError((_) => _finish(null));
    _playStory();
  }

  @override
  void dispose() {
    _secondTimer?.cancel();
    _holdTimer?.cancel();
    _tw.dispose();
    _breath.dispose();
    _ink.dispose();
    _flash.dispose();
    super.dispose();
  }

  List<String> _storyLines() {
    switch (widget.mode) {
      case WritingVeilMode.prologue:
        final quote = (widget.quote ?? '').trim();
        final head = quote.length > 24 ? '${quote.substring(0, 24)}…' : quote;
        return [
          if (head.isNotEmpty) '『$head』……',
          '是认真的一条线呢。',
          '让我为它写下第 0 话。',
          '（笔尖落在纸面上）',
        ];
      case WritingVeilMode.diary:
        return ['今天也收到你的日记了。', '让我看看……', '今晚的一话，正在成形。'];
      case WritingVeilMode.recap:
        return ['一整年的日子，都写在这里了。', '总集篇……要好好写。'];
    }
  }

  void _playStory() {
    if (_storyIndex < _story.length) {
      _hold = const Duration(milliseconds: 1600);
      _tw.start(_story[_storyIndex++]);
    } else {
      // 剧情独白播完还在等：换安抚池慢慢循环，秒数实时替换。
      _hold = const Duration(milliseconds: 3000);
      _tw.start(_sootheLine());
    }
  }

  String _sootheLine() {
    const pool = [
      '模型还在写。',
      '长一点的话，值得等。',
      '（纸页轻轻翻动）',
      '已经 {n}了……再等等喵。',
    ];
    final line = pool[_sootheIndex++ % pool.length];
    return line.replaceAll('{n}', _elapsedText());
  }

  void _onTyped() {
    if (_finished) return;
    _holdTimer?.cancel();
    _holdTimer = Timer(_hold, () {
      if (mounted && !_finished) _playStory();
    });
  }

  void _finish(GeneratedNight? result) async {
    if (_finished || !mounted) return;
    _finished = true;
    _secondTimer?.cancel();
    _holdTimer?.cancel();
    if (result == null) {
      Navigator.of(context).pop(null);
      return;
    }
    _flash.forward();
    await Future.delayed(const Duration(milliseconds: 480));
    if (mounted) Navigator.of(context).pop(result);
  }

  void _abandon() {
    if (_finished) return;
    _finished = true;
    Navigator.of(context).pop(null);
  }

  String _elapsedText() {
    if (_seconds < 60) return '$_seconds 秒';
    return '${_seconds ~/ 60} 分 ${_seconds % 60} 秒';
  }

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    final size = MediaQuery.sizeOf(context);
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: SceneBackdrop(
        background: widget.mode.background,
        child: ColoredBox(
          color: HonmeiColors.voidBlack.withValues(alpha: 0.35),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: compact ? const Alignment(0, 0.08) : const Alignment(0, 0.18),
                child: AnimatedBuilder(
                  animation: _breath,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, -3 * _breath.value),
                    child: child,
                  ),
                  child: LucySprite(
                    emotion: LucyEmotion.gentle,
                    height: size.height * (compact ? 0.42 : 0.66),
                  ),
                ),
              ),
              Positioned(
                top: inset.top + 14,
                left: 22,
                right: 22,
                child: Text(
                  'Lucy 正在执笔・${widget.mode.label}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: HonmeiColors.moon.withValues(alpha: 0.75),
                    fontSize: 13,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: inset.bottom + (compact ? 96 : 120),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 68,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Text(
                          _tw.shown,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: HonmeiColors.moon,
                            fontSize: 17,
                            height: 1.7,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _InkDots(controller: _ink),
                    const SizedBox(height: 14),
                    Text(
                      '已执笔 ${_elapsedText()}',
                      style: TextStyle(
                        color: HonmeiColors.paper.withValues(alpha: 0.55),
                        fontSize: 12,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 18,
                bottom: inset.bottom + 12,
                child: TextButton(
                  onPressed: _abandon,
                  style: TextButton.styleFrom(
                    foregroundColor: HonmeiColors.paper.withValues(alpha: 0.6),
                    textStyle: const TextStyle(fontSize: 13, letterSpacing: 1),
                  ),
                  child: const Text('先不等了'),
                ),
              ),
              IgnorePointer(
                child: FadeTransition(
                  opacity: _flash,
                  child: const ColoredBox(color: HonmeiColors.paper),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 三颗墨点依次晕开：不假装有百分比，只说明「在写」。
class _InkDots extends StatelessWidget {
  const _InkDots({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Opacity(
                opacity: _phase(i),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: HonmeiColors.moon,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 每颗点在循环里错开一拍：t∈[0,1] 淡入，[1,2] 淡出。
  double _phase(int i) {
    final t = (controller.value * 3 - i).clamp(0.0, 2.0);
    return t <= 1 ? t : 2 - t;
  }
}

/// 弹出执笔幕并等结果；null 表示用户先走了或生成未产出。
Future<GeneratedNight?> showWritingVeil(
  BuildContext context, {
  required WritingVeilMode mode,
  required Future<GeneratedNight?> future,
  String? quote,
}) {
    return Navigator.of(context).push<GeneratedNight?>(
      PageRouteBuilder<GeneratedNight?>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) =>
            WritingVeil(mode: mode, future: future, quote: quote),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
}
