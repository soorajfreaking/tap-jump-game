import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';

/// Foreground silhouettes that move fastest to sell depth.
class ForegroundLayerComponent extends PositionComponent
    with HasGameReference<JumpGame> {
  ForegroundLayerComponent({required this.speedMultiplier, int priority = 5})
      : _paint = Paint()..color = const Color(0xFF04121D).withValues(alpha: 0.32),
        super(priority: priority);

  final double speedMultiplier;
  final Paint _paint;
  final Random _random = Random();

  final List<_Blade> _blades = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = game.size;

    _blades.clear();
    final count = (game.size.x / 14).clamp(40, 140).toInt();
    for (int i = 0; i < count; i++) {
      _blades.add(
        _Blade(
          x: _random.nextDouble() * game.size.x,
          h: 10 + _random.nextDouble() * 28,
          w: 1.5 + _random.nextDouble() * 2.5,
          lean: (_random.nextDouble() - 0.5) * 6,
        ),
      );
    }
    _blades.sort((a, b) => a.x.compareTo(b.x));
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  @override
  void update(double dt) {
    super.update(dt);

    final dx = game.scrollSpeed * speedMultiplier * dt;
    for (final b in _blades) {
      b.x -= dx;
    }

    _blades.sort((a, b) => a.x.compareTo(b.x));
    final rightMostX = _blades.isEmpty ? 0.0 : _blades.last.x;
    while (_blades.isNotEmpty && _blades.first.x < -20) {
      final removed = _blades.removeAt(0);
      removed.x = rightMostX + 6 + _random.nextDouble() * 24;
      removed.h = 10 + _random.nextDouble() * 28;
      removed.w = 1.5 + _random.nextDouble() * 2.5;
      removed.lean = (_random.nextDouble() - 0.5) * 6;
      _blades.add(removed);
      _blades.sort((a, b) => a.x.compareTo(b.x));
    }
  }

  @override
  void render(Canvas canvas) {
    final y = game.groundY - 2;

    for (final b in _blades) {
      final path = Path()
        ..moveTo(b.x, y)
        ..lineTo(b.x + b.lean, y - b.h)
        ..lineTo(b.x + b.w, y)
        ..close();
      canvas.drawPath(path, _paint);
    }
  }
}

class _Blade {
  _Blade({required this.x, required this.h, required this.w, required this.lean});

  double x;
  double h;
  double w;
  double lean;
}
