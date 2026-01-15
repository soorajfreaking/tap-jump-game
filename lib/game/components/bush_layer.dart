import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';

class BushLayerComponent extends PositionComponent
    with HasGameReference<JumpGame> {
  BushLayerComponent({
    required this.speedMultiplier,
    int bushCount = 10,
    int priority = -2,
  })  : _bushCount = bushCount,
        _paint = Paint()..color = const Color(0xFF3D8B40),
        _paintDark = Paint()..color = const Color(0xFF2F6F32),
        super(priority: priority);

  final double speedMultiplier;
  final int _bushCount;

  final Random _random = Random();
  final Paint _paint;
  final Paint _paintDark;

  final List<_Bush> _bushes = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    size = game.size;

    _bushes.clear();
    double x = -100;
    for (int i = 0; i < _bushCount; i++) {
      final w = 35 + _random.nextDouble() * 55;
      x += w * (1.0 + _random.nextDouble() * 0.9);
      _bushes.add(_Bush(x: x, width: w, height: 18 + _random.nextDouble() * 18));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    final dx = game.scrollSpeed * speedMultiplier * dt;
    for (final b in _bushes) {
      b.x -= dx;
    }

    _bushes.sort((a, b) => a.x.compareTo(b.x));
    final rightMostX = _bushes.isEmpty ? 0.0 : _bushes.last.x;
    while (_bushes.isNotEmpty && (_bushes.first.x + _bushes.first.width) < -60) {
      final removed = _bushes.removeAt(0);
      removed.width = 35 + _random.nextDouble() * 55;
      removed.height = 18 + _random.nextDouble() * 18;
      removed.x = rightMostX + removed.width * (1.0 + _random.nextDouble() * 0.9);
      _bushes.add(removed);
      _bushes.sort((a, b) => a.x.compareTo(b.x));
    }
  }

  @override
  void render(Canvas canvas) {
    final groundY = game.groundY;
    for (final b in _bushes) {
      final baseY = groundY - 8;
      final w = b.width;
      final h = b.height;

      // 3 blobs + a darker shadow blob.
      canvas.drawCircle(Offset(b.x + w * 0.35, baseY), h * 0.65, _paint);
      canvas.drawCircle(Offset(b.x + w * 0.55, baseY - h * 0.25), h * 0.8, _paint);
      canvas.drawCircle(Offset(b.x + w * 0.75, baseY), h * 0.6, _paint);

      canvas.drawCircle(
        Offset(b.x + w * 0.55, baseY + h * 0.15),
        h * 0.55,
        _paintDark,
      );
    }
  }
}

class _Bush {
  _Bush({required this.x, required this.width, required this.height});

  double x;
  double width;
  double height;
}
