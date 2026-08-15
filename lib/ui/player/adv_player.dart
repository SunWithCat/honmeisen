import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/scene_script.dart';
import '../../domain/ending.dart';
import '../../services/bgm_session.dart';
import '../../theme/honmei_colors.dart';
import '../backgrounds/scene_backdrop.dart';
import '../layout/compact.dart';
import '../sprites/lucy_sprite.dart';
import '../widgets/choice_panel.dart';
import '../widgets/dialogue_box.dart';

class AdvPlayer extends StatefulWidget {
  const AdvPlayer({
    super.key,
    required this.script,
    required this.onChoice,
    this.degrade = 0,
    this.banner,
  });

  final SceneScript script;
  final ValueChanged<ChoiceOption> onChoice;
  final double degrade;
  final String? banner;

  @override
  State<AdvPlayer> createState() => AdvPlayerState();
}

class AdvPlayerState extends State<AdvPlayer> {
  int _index = 0;
  int _visibleChars = 0;
  LucyEmotion _emotion = LucyEmotion.gentle;
  Timer? _timer;
  var _chapterOpen = false;

  SceneBeat get _beat => widget.script.beats[_index];

  @override
  void initState() {
    super.initState();
    _emotion = widget.script.openingEmotion;
    _chapterOpen = parseEndingHint(widget.script.endingHint).opensChapter;
    BgmSession.instance.enter(widget.script.bgm);
    if (!_chapterOpen) {
      _startTypewriter();
    }
  }

  @override
  void didUpdateWidget(covariant AdvPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.script != widget.script) {
      _index = 0;
      _emotion = widget.script.openingEmotion;
      _chapterOpen = parseEndingHint(widget.script.endingHint).opensChapter;
      BgmSession.instance.enter(widget.script.bgm);
      if (_chapterOpen) {
        _timer?.cancel();
        _visibleChars = 0;
      } else {
        _startTypewriter();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    BgmSession.instance.leave();
    super.dispose();
  }

  void _startTypewriter() {
    _timer?.cancel();
    _visibleChars = 0;
    if (_beat is ChoiceBeat) return;
    _timer = Timer.periodic(const Duration(milliseconds: 22), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final text = _currentText();
      if (_visibleChars >= text.length || _beat is ChoiceBeat) {
        timer.cancel();
        return;
      }
      setState(() => _visibleChars += 1);
    });
  }

  String _currentText() {
    final beat = _beat;
    return switch (beat) {
      NarrationBeat(:final text) => text,
      LineBeat(:final text) => text,
      ChoiceBeat() => '',
    };
  }

  String? _speaker() {
    final beat = _beat;
    return switch (beat) {
      NarrationBeat() => null,
      LineBeat(:final speaker) => speaker,
      ChoiceBeat() => null,
    };
  }

  void advance() {
    if (_chapterOpen) {
      setState(() => _chapterOpen = false);
      _startTypewriter();
      return;
    }
    if (_beat is ChoiceBeat) return;
    final full = _currentText();
    if (_visibleChars < full.length) {
      _timer?.cancel();
      setState(() => _visibleChars = full.length);
      return;
    }
    if (_index >= widget.script.beats.length - 1) return;
    setState(() {
      _index += 1;
      final next = _beat;
      if (next is LineBeat) {
        _emotion = parseEmotion(next.emotion);
      }
    });
    _startTypewriter();
  }

  @override
  Widget build(BuildContext context) {
    final beat = _beat;
    final showingChoice = beat is ChoiceBeat;
    final text = _currentText();
    final shown = text.substring(0, _visibleChars.clamp(0, text.length));
    final compact = isCompact(context);
    final size = MediaQuery.sizeOf(context);
    final inset = MediaQuery.paddingOf(context);
    final hint = parseEndingHint(widget.script.endingHint);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: advance,
      child: SceneBackdrop(
        background:
            chapterBackdrop(hint) ?? parseBackground(widget.script.background),
        degrade: widget.degrade,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: compact
                  ? const Alignment(0, 0.12)
                  : const Alignment(0.55, 0.35),
              child: LucySprite(
                emotion: widget.degrade > 0.6 ? LucyEmotion.faded : _emotion,
                height: size.height * (compact ? 0.46 : 0.72),
                opacity: 1 - widget.degrade * 0.45,
              ),
            ),
            Positioned(
              top: inset.top + 10,
              left: compact ? 16 : 22,
              right: compact ? 16 : 22,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.script.title,
                      style: const TextStyle(
                        color: HonmeiColors.moon,
                        fontSize: 16,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.banner != null)
              Positioned(
                top: inset.top + 36,
                left: compact ? 16 : 22,
                right: compact ? 16 : 22,
                child: Text(
                  widget.banner!,
                  style: TextStyle(
                    color: HonmeiColors.sakura.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ),
            if (!_chapterOpen && showingChoice)
              ChoicePanel(beat: beat, onSelect: widget.onChoice)
            else if (!_chapterOpen)
              DialogueBox(
                speaker: _speaker(),
                text: shown,
                complete: _visibleChars >= text.length,
              ),
            if (_chapterOpen) _ChapterCard(script: widget.script),
          ],
        ),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.script});

  final SceneScript script;

  @override
  Widget build(BuildContext context) {
    final hint = parseEndingHint(script.endingHint);
    return ColoredBox(
      color: HonmeiColors.voidBlack.withValues(alpha: 0.72),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hint.chapterTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HonmeiColors.moon,
                  fontSize: 34,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                script.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: HonmeiColors.paper.withValues(alpha: 0.9),
                  fontSize: 18,
                ),
              ),
              if (script.routeHint.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  script.routeHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: HonmeiColors.sakura.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Text(
                '轻触继续',
                style: TextStyle(
                  color: HonmeiColors.paper.withValues(alpha: 0.55),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
