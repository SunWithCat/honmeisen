// ╔═══════════════════════════════════════════════════════════════╗
// ║  Ciallo～(∠・ω< )⌒☆                                          ║
// ║  本命線 Honmeisen — 把日常写成可玩的一话                     ║
// ║  "即使是在无尽的黑暗中，也要寻找那一丝光明。" —— CLANNAD     ║
// ╚═══════════════════════════════════════════════════════════════╝
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'theme/honmei_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: HonmeiColors.voidBlack,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ProviderScope(child: HonmeiApp()));
}
