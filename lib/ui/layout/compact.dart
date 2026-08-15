import 'package:flutter/material.dart';

/// 手机竖屏或窄窗：shortestSide 小于 600。
bool isCompact(BuildContext context) {
  return MediaQuery.sizeOf(context).shortestSide < 600;
}

EdgeInsets pagePadding(BuildContext context) {
  return isCompact(context)
      ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
      : const EdgeInsets.fromLTRB(28, 20, 28, 20);
}
