import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// A lightweight sky background that looks more "3D" via gradients + sun glow.
class SkyGradientComponent extends PositionComponent {
  SkyGradientComponent({int priority = -200}) : super(priority: priority);

  /// 0..1 looping value, where 0 is day and 1 is night.
  double cycle = 0;

  final Paint _paint = Paint();

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);

    final t = cycle.clamp(0.0, 1.0);
    final day = [
      const Color(0xFF0B3A63),
      const Color(0xFF2D8BD6),
      const Color(0xFF7DC6FF),
    ];
    final night = [
      const Color(0xFF030712),
      const Color(0xFF0B2447),
      const Color(0xFF1D3B5B),
    ];

    _paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(day[0], night[0], t)!,
        Color.lerp(day[1], night[1], t)!,
        Color.lerp(day[2], night[2], t)!,
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(rect);

    canvas.drawRect(rect, _paint);

    // Sun (day) / moon (night) glow.
    final sunCenter = Offset(size.x * 0.18, size.y * 0.18);
    final sunRadius = size.x * 0.13;
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(
            const Color(0xFFFFFFFF).withValues(alpha: 0.45),
            const Color(0xFFC7D2FE).withValues(alpha: 0.35),
            t,
          )!,
          const Color(0xFFFFFFFF).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius));

    canvas.drawCircle(sunCenter, sunRadius, sunPaint);

    // Stars (fade in at night).
    final starA = (t * 0.65).clamp(0.0, 0.65);
    if (starA > 0.01) {
      final starPaint = Paint()..color = Colors.white.withValues(alpha: starA);
      for (int i = 0; i < 40; i++) {
        final dx = (i * 97.0) % max(1.0, size.x);
        final dy = (i * 53.0) % max(1.0, size.y * 0.55);
        final r = 0.6 + (i % 5) * 0.12;
        canvas.drawCircle(Offset(dx, dy), r, starPaint);
      }
    }

    // Subtle vignette to add depth.
    final vignettePaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0x00000000),
          Color(0x33000000),
        ],
        stops: [0.60, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, vignettePaint);
  }
}
