import 'package:flutter/material.dart';

import '../../theme/honmei_colors.dart';
import '../layout/compact.dart';

class DialogueBox extends StatelessWidget {
  const DialogueBox({
    super.key,
    required this.speaker,
    required this.text,
    required this.complete,
  });

  final String? speaker;
  final String text;
  final bool complete;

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
          constraints: BoxConstraints(
            maxWidth: 920,
            minHeight: compact ? 112 : 148,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: HonmeiColors.paper.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: HonmeiColors.gold.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (speaker != null && speaker!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        speaker!,
                        style: const TextStyle(
                          color: HonmeiColors.dusk,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  Text(
                    text,
                    style: const TextStyle(
                      color: HonmeiColors.ink,
                      fontSize: 17,
                      height: 1.65,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        complete ? '▾' : '…',
                        style: TextStyle(
                          color: HonmeiColors.ink.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
