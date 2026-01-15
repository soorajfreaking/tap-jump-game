import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Simple ribbon trail following a target component.
class TrailComponent extends Component {
  TrailComponent({
    required this.target,
    required this.color,
    this.enabled = true,
  });

  final PositionComponent target;
  Color color;
  bool enabled;

  final List<_TrailPoint> _points = <_TrailPoint>[];

  // Tunables
  final double _maxAge = 0.35;
  final int _maxPoints = 28;

  @override
  void update(double dt) {
    if (!enabled || color == Colors.transparent) {
      _points.clear();
      return;
    }

    final wp = target.absoluteCenter;
    _points.add(_TrailPoint(x: wp.x, y: wp.y, age: 0));

    for (final p in _points) {
      p.age += dt;
    }

    _points.removeWhere((p) => p.age > _maxAge);
    while (_points.length > _maxPoints) {
      _points.removeAt(0);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!enabled || _points.length < 3 || color == Colors.transparent) return;

    final path = Path();
    final first = _points.first;
    path.moveTo(first.x, first.y);
    for (int i = 1; i < _points.length; i++) {
      final p = _points[i];
      path.lineTo(p.x, p.y);
    }

    // Width fades with age.
    final baseWidth = 10.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.35),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromLTWH(
          min(first.x, _points.last.x),
          min(first.y, _points.last.y),
          (first.x - _points.last.x).abs().clamp(1.0, 99999.0),
          (first.y - _points.last.y).abs().clamp(1.0, 99999.0),
        ),
      );

    // Render multiple passes for a soft glow.
    for (int i = 0; i < 3; i++) {
      final w = baseWidth * (1.0 - i * 0.28);
      paint
        ..strokeWidth = w
        ..color = color.withValues(alpha: 0.16 - i * 0.04);
      canvas.drawPath(path, paint);
    }
  }
}

class _TrailPoint {
  _TrailPoint({required this.x, required this.y, required this.age});

  double x;
  double y;
  double age;
}
