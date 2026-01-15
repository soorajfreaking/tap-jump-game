import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';
import 'player.dart';

enum PowerUpType { shield, slowMo, doubleJump, magnet }

class PowerUpComponent extends PositionComponent
    with CollisionCallbacks, HasGameReference<JumpGame> {
  PowerUpComponent({
    required this.type,
    required this.speed,
    required Vector2 position,
    required double size,
    required this.groundY,
    int priority = 0,
  })  : _paint = Paint()..color = _colorFor(type),
        _stroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: 0.65),
        _shadow = Paint()..color = const Color(0xFF000000).withValues(alpha: 0.16),
        super(
          position: position,
          size: Vector2.all(size),
          anchor: Anchor.center,
          priority: priority,
        );

  final PowerUpType type;
  final double speed;
  final double groundY;

  final Paint _paint;
  final Paint _stroke;
  final Paint _shadow;

  double _t = 0;

  static Color _colorFor(PowerUpType type) {
    switch (type) {
      case PowerUpType.shield:
        return const Color(0xFF4DD0E1);
      case PowerUpType.slowMo:
        return const Color(0xFFB388FF);
      case PowerUpType.doubleJump:
        return const Color(0xFFFF8A65);
      case PowerUpType.magnet:
        return const Color(0xFFFFD54F);
    }
  }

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

    // Hover.
    y += (dt * 40) * (sin(_t * 4) * 0.15);

    if (x + width < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final r = width / 2;
    final center = Offset(r, r);

    // Ground shadow.
    final shadowY = r + (groundY - y);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(r, shadowY), width: r * 1.9, height: r * 0.55),
      _shadow,
    );

    final bodyRect = Rect.fromCircle(center: center, radius: r);
    final base = _colorFor(type);
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(Colors.white, base, 0.15)!,
          base,
          Color.lerp(Colors.black, base, 0.55)!,
        ],
        stops: const [0.0, 0.55, 1.0],
        center: const Alignment(-0.35, -0.35),
      ).createShader(bodyRect);

    canvas.drawCircle(center, r, bodyPaint);
    canvas.drawCircle(center, r, _paint);
    canvas.drawCircle(center, r, _stroke);

    // Simple icon.
    final p = Paint()..color = Colors.white.withValues(alpha: 0.85);
    switch (type) {
      case PowerUpType.shield:
        final path = Path()
          ..moveTo(r, r * 0.35)
          ..quadraticBezierTo(r * 0.25, r * 0.6, r, r * 0.85)
          ..quadraticBezierTo(r * 1.75, r * 0.6, r, r * 0.35)
          ..close();
        canvas.drawPath(path, p);
        break;
      case PowerUpType.slowMo:
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r * 0.55),
          -1.8,
          4.2,
          false,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        canvas.drawLine(
          center,
          Offset(r, r * 0.52),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          center,
          Offset(r * 1.25, r),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
        break;
      case PowerUpType.doubleJump:
        final points = <Offset>[
          Offset(r * 0.45, r * 0.85),
          Offset(r * 0.75, r * 0.55),
          Offset(r * 0.75, r * 0.75),
          Offset(r * 1.1, r * 0.35),
          Offset(r * 0.95, r * 0.7),
          Offset(r * 1.3, r * 0.35),
          Offset(r * 1.25, r * 0.8),
        ];
        final path = Path()..addPolygon(points, true);
        canvas.drawPath(path, p);
        break;
      case PowerUpType.magnet:
        // Simple magnet "U".
        final stroke = Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;

        final u = Path()
          ..moveTo(r * 0.6, r * 0.35)
          ..lineTo(r * 0.6, r * 0.70)
          ..quadraticBezierTo(r * 0.6, r * 0.88, r * 0.78, r * 0.88)
          ..lineTo(r * 1.22, r * 0.88)
          ..quadraticBezierTo(r * 1.4, r * 0.88, r * 1.4, r * 0.70)
          ..lineTo(r * 1.4, r * 0.35);
        canvas.drawPath(u, stroke);
        canvas.drawLine(Offset(r * 0.55, r * 0.35), Offset(r * 0.65, r * 0.35), stroke);
        canvas.drawLine(Offset(r * 1.35, r * 0.35), Offset(r * 1.45, r * 0.35), stroke);
        break;
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (other is PlayerComponent) {
      game.activatePowerUp(type, position);
      removeFromParent();
    }
  }
}
