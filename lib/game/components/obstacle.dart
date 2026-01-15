import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

enum ObstacleKind { rock, cactus, bird }

class ObstacleComponent extends RectangleComponent with CollisionCallbacks {
  ObstacleComponent({
    required this.speed,
    required this.kind,
    required double groundY,
    required Vector2 position,
    required Vector2 size,
    double? yOverride,
    int priority = 0,
  }) : super(
          position: position,
          size: size,
          anchor: Anchor.bottomLeft,
          paint: Paint()..color = _colorFor(kind),
          priority: priority,
        ) {
    this.groundY = groundY;
    // Sit on ground unless it's a flying obstacle.
    if (kind == ObstacleKind.bird) {
      // A flying obstacle: keep some clearance above the ground.
      y = yOverride ?? (groundY - 60);
    } else {
      y = groundY;
    }
  }

  final double speed;
  final ObstacleKind kind;
  late final double groundY;

  final Paint _shadow = Paint()..color = const Color(0xFF000000).withValues(alpha: 0.22);

  static Color _colorFor(ObstacleKind kind) {
    switch (kind) {
      case ObstacleKind.rock:
        return const Color(0xFF2D3436);
      case ObstacleKind.cactus:
        return const Color(0xFF1E7A3A);
      case ObstacleKind.bird:
        return const Color(0xFF6D214F);
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Slightly forgiving hitboxes so visuals can be chunky without feeling unfair.
    switch (kind) {
      case ObstacleKind.cactus:
        add(
          RectangleHitbox.relative(
            Vector2(0.78, 0.90),
            parentSize: size,
            position: Vector2(size.x * 0.11, size.y * 0.10),
          ),
        );
        break;
      case ObstacleKind.rock:
        add(
          RectangleHitbox.relative(
            Vector2(0.86, 0.86),
            parentSize: size,
            position: Vector2(size.x * 0.07, size.y * 0.14),
          ),
        );
        break;
      case ObstacleKind.bird:
        add(
          RectangleHitbox.relative(
            Vector2(0.86, 0.76),
            parentSize: size,
            position: Vector2(size.x * 0.07, size.y * 0.12),
          ),
        );
        break;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    x -= speed * dt;

    if (x + width < 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, width, height);

    // Ground shadow (note: for birds, y is above ground, so shadow is below).
    final shadowLocalY = height + (groundY - y);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(width * 0.52, shadowLocalY),
        width: width * 1.15,
        height: max(6.0, height * 0.22),
      ),
      _shadow,
    );

    // Shaded body (simple bevel/gradient).
    final base = _colorFor(kind);
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(Colors.white, base, 0.18)!,
          base,
          Color.lerp(Colors.black, base, 0.55)!,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);

    // Special-case cactus to feel more like a cactus silhouette.
    if (kind == ObstacleKind.cactus) {
      final dark = Color.lerp(Colors.black, base, 0.70)!;
      final light = Color.lerp(Colors.white, base, 0.35)!;

      final stemW = width * 0.42;
      final stemX = (width - stemW) / 2;
      final stemRect = Rect.fromLTWH(stemX, 0, stemW, height);

      final armW = width * 0.30;
      final armH = height * 0.32;
      final armY = height * 0.46;

      // Arms attach to the stem.
      final leftArm = RRect.fromRectAndRadius(
        Rect.fromLTWH(stemX - armW * 0.78, armY, armW, armH),
        Radius.circular(min(12.0, armW * 0.45)),
      );
      final rightArm = RRect.fromRectAndRadius(
        Rect.fromLTWH(stemX + stemW - armW * 0.22, armY - armH * 0.18, armW, armH),
        Radius.circular(min(12.0, armW * 0.45)),
      );

      final stem = RRect.fromRectAndRadius(
        stemRect,
        Radius.circular(min(16.0, stemW * 0.45)),
      );

      // Fill silhouette.
      canvas.drawRRect(leftArm, bodyPaint);
      canvas.drawRRect(rightArm, bodyPaint);
      canvas.drawRRect(stem, bodyPaint);

      // Subtle outline so it reads as cactus on dark backgrounds.
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.black.withValues(alpha: 0.12);
      canvas.drawRRect(leftArm, outline);
      canvas.drawRRect(rightArm, outline);
      canvas.drawRRect(stem, outline);

      // Vertical ridges.
      final ridgePaint = Paint()
        ..strokeWidth = max(1.2, width * 0.018)
        ..color = light.withValues(alpha: 0.22);
      for (int i = 0; i < 4; i++) {
        final t = (i + 1) / 5;
        final x = stemRect.left + stemRect.width * t;
        canvas.drawLine(Offset(x, height * 0.06), Offset(x, height * 0.96), ridgePaint);
      }

      // A few spines.
      final spine = Paint()
        ..strokeWidth = max(1.0, width * 0.015)
        ..strokeCap = StrokeCap.round
        ..color = dark.withValues(alpha: 0.55);
      for (int i = 0; i < 10; i++) {
        final yy = height * (0.16 + i * 0.075);
        final side = (i.isEven) ? -1.0 : 1.0;
        final baseX = stemRect.center.dx + side * stemRect.width * 0.52;
        canvas.drawLine(Offset(baseX, yy), Offset(baseX + side * 4.0, yy - 3.0), spine);
      }

      // Top highlight.
      canvas.drawRRect(
        stem.deflate(2.0).shift(Offset(0, -height * 0.01)),
        Paint()..color = Colors.white.withValues(alpha: 0.06),
      );

      return;
    }

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rrect, bodyPaint);

    // Rim highlight.
    canvas.drawRRect(
      rrect.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.10),
    );

    // Add a little silhouette flair.
    switch (kind) {
      case ObstacleKind.rock:
        // Facets.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(width * 0.12, height * 0.18, width * 0.38, height * 0.34),
            const Radius.circular(6),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.10),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(width * 0.52, height * 0.52, width * 0.28, height * 0.28),
            const Radius.circular(6),
          ),
          Paint()..color = Colors.black.withValues(alpha: 0.10),
        );
        break;
      case ObstacleKind.cactus:
        // Cactus is handled above with a dedicated silhouette.
        break;
      case ObstacleKind.bird:
        // Wings.
        final wingPaint = Paint()..color = Colors.white.withValues(alpha: 0.16);
        final wingShadow = Paint()..color = Colors.black.withValues(alpha: 0.10);

        canvas.drawCircle(
          Offset(width * 0.35, height * 0.36),
          min(width, height) * 0.20,
          wingShadow,
        );
        canvas.drawCircle(
          Offset(width * 0.65, height * 0.36),
          min(width, height) * 0.20,
          wingShadow,
        );

        canvas.drawCircle(
          Offset(width * 0.35, height * 0.33),
          min(width, height) * 0.18,
          wingPaint,
        );
        canvas.drawCircle(
          Offset(width * 0.65, height * 0.33),
          min(width, height) * 0.18,
          wingPaint,
        );
        break;
    }
  }
}
