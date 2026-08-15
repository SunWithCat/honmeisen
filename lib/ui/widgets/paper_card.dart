import 'package:flutter/material.dart';

import '../../theme/honmei_colors.dart';

class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding,
    this.scrollable = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = DefaultTextStyle(
      style: const TextStyle(
        color: HonmeiColors.ink,
        height: 1.55,
        fontSize: 15,
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HonmeiColors.paper.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: scrollable
            ? SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: padding ?? const EdgeInsets.all(22),
                child: content,
              )
            : Padding(
                padding: padding ?? const EdgeInsets.all(22),
                child: content,
              ),
      ),
    );
  }
}
