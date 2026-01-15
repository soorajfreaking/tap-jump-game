import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';
import 'player.dart';

class CoinComponent extends PositionComponent
    with CollisionCallbacks, HasGameReference<JumpGame> {
  CoinComponent({
    required this.speed,
    required Vector2 position,
    required double radius,
    required this.groundY,
    int priority = 0,
  })  : _radius = radius,
        _paint = Paint()..color = const Color(0xFFFFD54F),
        _stroke = Paint()
          ..color = const Color(0xFFFFB300)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
        _shadow = Paint()..color = const Color(0xFF000000).withValues(alpha: 0.18),
        super(
          position: position,
          size: Vector2.all(radius * 2),
          anchor: Anchor.center,
          priority: priority,
        );

  final double speed;
  final double groundY;
  final double _radius;
  final Paint _paint;
  final Paint _stroke;
  final Paint _shadow;

  double _t = 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);

    _t += dt;
    x -= speed * dt;

    // Magnet pull.
    if (game.magnetActive) {
      final toPlayer = game.playerCenter - position;
      final dist = toPlayer.length;
      if (dist < 240) {
        final pull = (1.0 - (dist / 240)).clamp(0.0, 1.0);
        position += toPlayer.normalized() * (pull * 720 * dt);
      }
    }

    // Small “bob” animation.
    y += sin(_t * 6) * 0.15;

    if (x + width < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(_radius, _radius);

    // Ground shadow (local coordinate space).
    final shadowY = _radius + (groundY - y);
    final shadowW = _radius * 1.7;
    final shadowH = _radius * 0.55;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(_radius, shadowY), width: shadowW, height: shadowH),
      _shadow,
    );

    // Metallic gradient body.
    final bodyRect = Rect.fromCircle(center: center, radius: _radius);
    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xFFFFF9C4),
          Color(0xFFFFD54F),
          Color(0xFFFFB300),
        ],
        stops: [0.0, 0.55, 1.0],
        center: Alignment(-0.35, -0.35),
      ).createShader(bodyRect);

    canvas.drawCircle(center, _radius, bodyPaint);
    canvas.drawCircle(center, _radius, _paint);
    canvas.drawCircle(center, _radius, _stroke);

    // Simple shine.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: _radius * 0.75),
      -pi / 2,
      pi / 2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Extra specular dot.
    canvas.drawCircle(
      Offset(_radius * 0.70, _radius * 0.55),
      _radius * 0.09,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (other is PlayerComponent) {
      game.collectCoin(position);
      removeFromParent();
    }
  }
}
