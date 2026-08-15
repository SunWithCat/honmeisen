import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/scene_script.dart';
import '../../theme/honmei_colors.dart';

class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({
    super.key,
    required this.background,
    this.degrade = 0,
    this.child,
  });

  final SceneBackground background;
  final double degrade;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: _BackdropPainter(background: background, degrade: degrade),
        ),
        ?child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.background, required this.degrade});

  final SceneBackground background;
  final double degrade;

  bool get _nightRoom =>
      background == SceneBackground.roomNight ||
      background == SceneBackground.roomNightRain;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = _sky(size).createShader(rect));

    switch (background) {
      case SceneBackground.sky:
        _stars(canvas, size, 48, heightFactor: 0.62);
        _skyMoon(canvas, Offset(size.width * 0.78, size.height * 0.16), 38);
      case SceneBackground.roomNight:
        _room(canvas, size, const Color(0xFF8AA7C8));
      case SceneBackground.roomNightRain:
        _room(canvas, size, const Color(0xFF6E8AA8));
        _rain(canvas, size);
      case SceneBackground.roomDusk:
        _room(canvas, size, const Color(0xFFE39A6A));
      case SceneBackground.roomMorning:
        _room(canvas, size, const Color(0xFFF2D4A0));
      case SceneBackground.voidBg:
        _stars(canvas, size, 12, heightFactor: 1);
    }

    if (degrade > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..color = HonmeiColors.voidBlack.withValues(
            alpha: 0.22 + degrade * 0.38,
          ),
      );
    }
  }

  Gradient _sky(Size size) {
    switch (background) {
      case SceneBackground.roomDusk:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1730), Color(0xFF6A3340), Color(0xFF1A1018)],
        );
      case SceneBackground.roomMorning:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8FA6C8), Color(0xFFE8D2B0), Color(0xFF2A2430)],
        );
      case SceneBackground.voidBg:
        return const LinearGradient(
          colors: [Color(0xFF07050C), Color(0xFF120C18)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      default:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0714), Color(0xFF1B1430), Color(0xFF0E0A16)],
        );
    }
  }

  void _stars(
    Canvas canvas,
    Size size,
    int count, {
    required double heightFactor,
    Rect? clip,
  }) {
    final random = math.Random(7);
    final paint = Paint()..color = HonmeiColors.moon.withValues(alpha: 0.7);
    for (var i = 0; i < count; i++) {
      final dx =
          (clip?.left ?? 0) + random.nextDouble() * (clip?.width ?? size.width);
      final dy =
          (clip?.top ?? 0) +
          random.nextDouble() * (clip?.height ?? size.height * heightFactor);
      canvas.drawCircle(Offset(dx, dy), random.nextDouble() * 1.5 + 0.5, paint);
    }
  }

  void _skyMoon(Canvas canvas, Offset c, double radius) {
    canvas.drawCircle(
      c,
      radius * 1.7,
      Paint()..color = HonmeiColors.moon.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      c,
      radius * 1.25,
      Paint()..color = HonmeiColors.moon.withValues(alpha: 0.22),
    );
    canvas.drawCircle(c, radius, Paint()..color = const Color(0xFFF3E2B8));
    canvas.drawCircle(
      c.translate(-radius * 0.28, -radius * 0.12),
      radius * 0.82,
      Paint()..color = const Color(0xFFE4C98A).withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      c.translate(radius * 0.22, radius * 0.18),
      radius * 0.16,
      Paint()..color = const Color(0xFFD4B56A).withValues(alpha: 0.28),
    );
  }

  void _room(Canvas canvas, Size size, Color windowLight) {
    final w = size.width;
    final h = size.height;
    final floorTop = h * 0.64;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, floorTop),
      Paint()..color = const Color(0xFF2C2036),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, floorTop, w, h - floorTop),
      Paint()..color = const Color(0xFF1C1412),
    );

    final board = Paint()
      ..color = const Color(0xFF3A2820).withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    for (var i = 1; i <= 7; i++) {
      final y = floorTop + (h - floorTop) * (i / 8);
      canvas.drawLine(Offset(0, y), Offset(w, y), board);
    }

    canvas.drawRect(
      Rect.fromLTWH(0, floorTop - 10, w, 10),
      Paint()..color = const Color(0xFF3A2A28),
    );

    _window(canvas, size, windowLight);
    _desk(canvas, size);
    _lamp(canvas, size);
  }

  void _window(Canvas canvas, Size size, Color light) {
    final frame = Rect.fromLTWH(
      size.width * 0.06,
      size.height * 0.09,
      size.width * 0.34,
      size.height * 0.40,
    );
    final glass = frame.deflate(11);
    final wood = const Color(0xFF4A342C);
    final woodDark = const Color(0xFF2E201C);

    canvas.drawRRect(
      RRect.fromRectAndRadius(frame.inflate(7), const Radius.circular(3)),
      Paint()..color = woodDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(2)),
      Paint()..color = wood,
    );

    canvas.save();
    canvas.clipRect(glass);
    canvas.drawRect(
      glass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            light.withValues(alpha: 0.92),
            light.withValues(alpha: 0.55),
            light.withValues(alpha: 0.28),
          ],
        ).createShader(glass),
    );
    if (_nightRoom) {
      _stars(canvas, size, 16, heightFactor: 1, clip: glass);
      _skyMoon(
        canvas,
        Offset(
          glass.left + glass.width * 0.72,
          glass.top + glass.height * 0.28,
        ),
        math.min(glass.width, glass.height) * 0.16,
      );
    }
    canvas.restore();

    final bar = Paint()
      ..color = wood
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(glass.centerLeft, glass.centerRight, bar);
    canvas.drawLine(glass.topCenter, glass.bottomCenter, bar);
    canvas.drawRect(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = wood,
    );

    final sill = Rect.fromLTWH(
      frame.left - 10,
      frame.bottom - 4,
      frame.width + 20,
      14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sill, const Radius.circular(2)),
      Paint()..color = const Color(0xFF5A4034),
    );
    canvas.drawRect(
      Rect.fromLTWH(sill.left + 4, sill.bottom, sill.width - 8, 5),
      Paint()..color = woodDark,
    );
  }

  void _desk(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final topY = h * 0.70;
    final frontY = h * 0.76;
    final left = w * 0.38;
    final right = w * 0.94;

    final top = Path()
      ..moveTo(left + 10, topY)
      ..lineTo(right - 6, topY)
      ..lineTo(right + 8, frontY)
      ..lineTo(left - 8, frontY)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0xFF6A4A36));
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF8A6A4E).withValues(alpha: 0.7),
    );

    final apron = Path()
      ..moveTo(left - 8, frontY)
      ..lineTo(right + 8, frontY)
      ..lineTo(right + 6, frontY + h * 0.045)
      ..lineTo(left - 6, frontY + h * 0.045)
      ..close();
    canvas.drawPath(apron, Paint()..color = const Color(0xFF4A3228));

    final leg = Paint()..color = const Color(0xFF3A241C);
    final legW = 14.0;
    final legTop = frontY + h * 0.04;
    canvas.drawRect(Rect.fromLTWH(left + 18, legTop, legW, h * 0.16), leg);
    canvas.drawRect(Rect.fromLTWH(right - 36, legTop, legW, h * 0.16), leg);

    final paper = Paint()..color = HonmeiColors.paper.withValues(alpha: 0.88);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.48, topY + 8, w * 0.16, h * 0.035),
        const Radius.circular(2),
      ),
      paper,
    );
    canvas.save();
    canvas.translate(w * 0.58, topY + 14);
    canvas.rotate(-0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.13, height: h * 0.03),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFE8D4B8).withValues(alpha: 0.9),
    );
    canvas.restore();
  }

  void _lamp(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = Offset(w * 0.84, h * 0.70);
    final stemTop = Offset(base.dx, h * 0.58);
    final shadeW = w * 0.07;
    final shadeH = h * 0.055;

    canvas.drawCircle(
      stemTop.translate(0, shadeH * 0.2),
      shadeW * 1.6,
      Paint()..color = HonmeiColors.gold.withValues(alpha: 0.16),
    );

    final shade = Path()
      ..moveTo(stemTop.dx - shadeW * 0.45, stemTop.dy)
      ..lineTo(stemTop.dx + shadeW * 0.45, stemTop.dy)
      ..lineTo(stemTop.dx + shadeW, stemTop.dy + shadeH)
      ..lineTo(stemTop.dx - shadeW, stemTop.dy + shadeH)
      ..close();
    canvas.drawPath(shade, Paint()..color = const Color(0xFFE8C36A));
    canvas.drawPath(
      Path()
        ..moveTo(stemTop.dx - shadeW * 0.28, stemTop.dy + 3)
        ..lineTo(stemTop.dx + shadeW * 0.28, stemTop.dy + 3)
        ..lineTo(stemTop.dx + shadeW * 0.62, stemTop.dy + shadeH - 2)
        ..lineTo(stemTop.dx - shadeW * 0.62, stemTop.dy + shadeH - 2)
        ..close(),
      Paint()..color = const Color(0xFFFFF1C2).withValues(alpha: 0.55),
    );

    canvas.drawLine(
      Offset(stemTop.dx, stemTop.dy + shadeH),
      base,
      Paint()
        ..color = const Color(0xFF3A2A22)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: base, width: 28, height: 8),
      Paint()..color = const Color(0xFF2A1C16),
    );
  }

  void _rain(Canvas canvas, Size size) {
    final random = math.Random(3);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.drawLine(Offset(x, y), Offset(x - 6, y + 18), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) {
    return oldDelegate.background != background ||
        oldDelegate.degrade != degrade;
  }
}
