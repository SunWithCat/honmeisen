import 'package:flutter/material.dart';

import 'honmei_colors.dart';

ThemeData buildHonmeiTheme() {
  const ink = HonmeiColors.ink;
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: HonmeiColors.voidBlack,
    colorScheme: const ColorScheme.dark(
      primary: HonmeiColors.gold,
      secondary: HonmeiColors.sakura,
      surface: HonmeiColors.night,
      onSurface: HonmeiColors.paper,
    ),
    fontFamily: 'Microsoft YaHei',
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: HonmeiColors.paper,
      displayColor: HonmeiColors.moon,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HonmeiColors.paper.withValues(alpha: 0.94),
      hintStyle: TextStyle(color: ink.withValues(alpha: 0.45)),
      labelStyle: const TextStyle(color: ink),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
