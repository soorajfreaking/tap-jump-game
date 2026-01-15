import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';

class HillsLayerComponent extends PositionComponent
    with HasGameReference<JumpGame> {
  HillsLayerComponent({
    required this.speedMultiplier,
    required this.color,
    required this.baselineOffset,
    required this.minRadius,
    required this.maxRadius,
    int hillCount = 7,
    int priority = -4,
  })  : _hillCount = hillCount,
        _paint = Paint()..color = color,
        super(priority: priority);

  final double speedMultiplier;
  final Color color;
  final double baselineOffset;
  final double minRadius;
  final double maxRadius;
  final int _hillCount;

  final Random _random = Random();
  final Paint _paint;

  late double _baselineY;
  final List<_Hill> _hills = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    size = game.size;
    _baselineY = game.groundY - baselineOffset;

    _hills.clear();
    double x = -150;
    for (int i = 0; i < _hillCount; i++) {
      final r = _randRadius();
      x += r * (0.9 + _random.nextDouble() * 0.35);
      _hills.add(_Hill(centerX: x, radius: r));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    _baselineY = game.groundY - baselineOffset;

    final dx = game.scrollSpeed * speedMultiplier * dt;
    for (final h in _hills) {
      h.centerX -= dx;
    }

    // Wrap hills.
    _hills.sort((a, b) => a.centerX.compareTo(b.centerX));
    final rightMostX = _hills.isEmpty ? 0.0 : _hills.last.centerX;
    while (_hills.isNotEmpty && (_hills.first.centerX + _hills.first.radius) < -80) {
      final removed = _hills.removeAt(0);
      removed.centerX = rightMostX + removed.radius * (0.95 + _random.nextDouble() * 0.35);
      removed.radius = _randRadius();
      _hills.add(removed);
      _hills.sort((a, b) => a.centerX.compareTo(b.centerX));
    }
  }

  double _randRadius() => minRadius + _random.nextDouble() * (maxRadius - minRadius);

  @override
  void render(Canvas canvas) {
    // Fill hills as circles clipped at baseline.
    final clip = Rect.fromLTWH(0, 0, game.size.x, _baselineY);
    canvas.save();
    canvas.clipRect(clip);

    for (final h in _hills) {
      final center = Offset(h.centerX, _baselineY);
      canvas.drawCircle(center, h.radius, _paint);
    }

    canvas.restore();

    // A soft edge at baseline.
    canvas.drawRect(
      Rect.fromLTWH(0, _baselineY - 2, game.size.x, 4),
      Paint()..color = color.withValues(alpha: 0.9),
    );
  }
}

class _Hill {
  _Hill({required this.centerX, required this.radius});

  double centerX;
  double radius;
}
