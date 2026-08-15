import 'package:flutter/material.dart';

import '../../data/models/scene_script.dart';

/// わたおきば「女性17・雪女」josei_17_yuki。
/// https://wataokiba.net/
class LucySprite extends StatelessWidget {
  const LucySprite({
    super.key,
    required this.emotion,
    this.height = 420,
    this.opacity = 1,
  });

  final LucyEmotion emotion;
  final double height;
  final double opacity;

  static const _dir = 'assets/sprites/josei_17_yuki/png';

  static String assetFor(LucyEmotion emotion) {
    return switch (emotion) {
      LucyEmotion.gentle => '$_dir/josei_17_a.png',
      LucyEmotion.happy => '$_dir/josei_17_g.png',
      LucyEmotion.serious => '$_dir/josei_17_c.png',
      LucyEmotion.troubled => '$_dir/josei_17_f.png',
      LucyEmotion.faded => '$_dir/josei_17_d.png',
    };
  }

  @override
  Widget build(BuildContext context) {
    final faded = emotion == LucyEmotion.faded;
    Widget image = Image.asset(
      assetFor(emotion),
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    if (faded) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.4,
          0.4,
          0.4,
          0,
          18,
          0.35,
          0.35,
          0.35,
          0,
          16,
          0.45,
          0.35,
          0.45,
          0,
          28,
          0,
          0,
          0,
          0.82,
          0,
        ]),
        child: image,
      );
    }
    return Opacity(opacity: opacity.clamp(0.18, 1), child: image);
  }
}
