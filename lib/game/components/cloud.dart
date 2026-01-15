import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class CloudComponent extends PositionComponent with HasGameReference<FlameGame> {
  CloudComponent({
    required this.speed,
    required this.depth,
    required this.random,
    required Vector2 position,
    required Vector2 size,
    int priority = -5,
  })  : _paint = Paint(),
        _shadow = Paint(),
        super(
          position: position,
          size: size,
          priority: priority,
        );

  final double speed;
  final double depth;
  final Random random;
  final Paint _paint;
  final Paint _shadow;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final a = (0.30 + depth * 0.55).clamp(0.25, 0.90);
    _paint.color = const Color(0xFFFFFFFF).withValues(alpha: a);
    _shadow.color = const Color(0xFF000000).withValues(alpha: 0.10 + depth * 0.08);
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Far clouds drift slower.
    final drift = speed * (0.35 + depth * 0.85);
    x -= drift * dt;

    // Wrap around.
    if (x + width < 0) {
      x = game.size.x + random.nextDouble() * 150;
      y = 20 + random.nextDouble() * (game.size.y * 0.35);
    }
  }

  @override
  void render(Canvas canvas) {
    // Draw a simple “puffy” cloud from 3-4 circles.
    final double w = width;
    final double h = height;

    // Soft drop shadow for depth.
    final shadowOffset = Offset(2 + depth * 2, 3 + depth * 2);
    canvas.save();
    canvas.translate(shadowOffset.dx, shadowOffset.dy);

    final r1 = Offset(w * 0.25, h * 0.65);
    final r2 = Offset(w * 0.45, h * 0.45);
    final r3 = Offset(w * 0.65, h * 0.65);
    final r4 = Offset(w * 0.50, h * 0.75);

    canvas.drawCircle(r1, h * 0.28, _shadow);
    canvas.drawCircle(r2, h * 0.35, _shadow);
    canvas.drawCircle(r3, h * 0.28, _shadow);
    canvas.drawCircle(r4, h * 0.22, _shadow);
    canvas.restore();

    // Cloud body.
    canvas.drawCircle(r1, h * 0.28, _paint);
    canvas.drawCircle(r2, h * 0.35, _paint);
    canvas.drawCircle(r3, h * 0.28, _paint);
    canvas.drawCircle(r4, h * 0.22, _paint);
  }
}
