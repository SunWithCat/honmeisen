import 'package:flutter/material.dart';

import '../../theme/honmei_colors.dart';

class MenuButton extends StatelessWidget {
  const MenuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.wide = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool wide;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expand ? double.infinity : (wide ? 280 : 220),
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: HonmeiColors.paper,
          side: const BorderSide(color: HonmeiColors.moon, width: 1.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          backgroundColor: HonmeiColors.night.withValues(alpha: 0.55),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: expand ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            letterSpacing: expand ? 1 : 2,
            fontSize: expand ? 15 : 16,
          ),
        ),
      ),
    );
  }
}

/// 底部动作行：两个按钮均分宽度，中间留缝。
class MenuButtonRow extends StatelessWidget {
  const MenuButtonRow({super.key, required this.children});

  final List<({String label, VoidCallback? onPressed})> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: MenuButton(
              label: children[i].label,
              onPressed: children[i].onPressed,
              expand: true,
            ),
          ),
        ],
      ],
    );
  }
}
