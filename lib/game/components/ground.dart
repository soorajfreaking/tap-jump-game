import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Ground plane with gradient + small noise specks for depth.
class GroundComponent extends PositionComponent {
  GroundComponent({required this.groundY, int priority = -1})
      : super(priority: priority);

  double groundY;

  final Random _random = Random();
  final Paint _paint = Paint();
  final Paint _topLine = Paint()..color = const Color(0xFF3E8E32);
  final Paint _speck = Paint()..color = const Color(0x33223A1C);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, groundY, size.x, size.y - groundY);

    _paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF79C95A),
        Color(0xFF49A23E),
        Color(0xFF2E7D32),
      ],
      stops: [0.0, 0.35, 1.0],
    ).createShader(rect);

    canvas.drawRect(rect, _paint);

    // Ground top edge.
    canvas.drawRect(Rect.fromLTWH(0, groundY - 2, size.x, 2), _topLine);

    // Tiny specks (deterministic-ish based on current size).
    final speckCount = (size.x / 18).clamp(16, 120).toInt();
    for (int i = 0; i < speckCount; i++) {
      final dx = (i * 19.0 + (size.x * 0.07)) % size.x;
      final dy = groundY + 8 + (_random.nextDouble() * 90);
      final r = 0.8 + _random.nextDouble() * 1.4;
      canvas.drawCircle(Offset(dx, dy), r, _speck);
    }
  }
}
