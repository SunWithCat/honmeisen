import 'package:flutter/material.dart';

import '../../data/models/scene_script.dart';
import '../../theme/honmei_colors.dart';
import '../layout/compact.dart';

class ChoicePanel extends StatelessWidget {
  const ChoicePanel({super.key, required this.beat, required this.onSelect});

  final ChoiceBeat beat;
  final ValueChanged<ChoiceOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 24,
          0,
          compact ? 12 : 24,
          compact ? 12 + bottom : 28,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: compact ? 420 : 640),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (beat.prompt.trim().isNotEmpty) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: HonmeiColors.paper.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: HonmeiColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          beat.prompt,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: HonmeiColors.ink,
                            fontSize: 16,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                for (final option in beat.options) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => onSelect(option),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HonmeiColors.paper,
                        backgroundColor: HonmeiColors.night.withValues(
                          alpha: 0.86,
                        ),
                        side: const BorderSide(color: HonmeiColors.sakura),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 18,
                        ),
                      ),
                      child: Text(option.text, textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
