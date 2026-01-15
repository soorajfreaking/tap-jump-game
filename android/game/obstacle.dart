import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class Player extends RectangleComponent {
  final double groundY;
  double velocity = 0;

  Player({required this.groundY})
      : super(
          size: Vector2(100, 100),
          anchor: Anchor.bottomCenter,
          paint: Paint()..color = Colors.yellow,
        );

  @override
  void update(double dt) {
    super.update(dt);

    velocity += 1400 * dt;
    y += velocity * dt;

    if (y >= groundY) {
      y = groundY;
      velocity = 0;
    }
  }

  void jump() {
    if (velocity == 0) {
      velocity = -600;
    }
  }
}