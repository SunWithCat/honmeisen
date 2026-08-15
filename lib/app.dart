import 'package:flutter/material.dart';

import 'theme/honmei_theme.dart';
import 'ui/screens/title_screen.dart';

class HonmeiApp extends StatelessWidget {
  const HonmeiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '本命線',
      debugShowCheckedModeBanner: false,
      theme: buildHonmeiTheme(),
      home: const TitleScreen(),
    );
  }
}
