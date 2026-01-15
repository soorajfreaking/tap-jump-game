import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../jump_game.dart';
import 'obstacle.dart';

class PlayerComponent extends SpriteAnimationComponent
    with CollisionCallbacks, HasGameReference<JumpGame> {
  PlayerComponent({
    required this.groundY,
    required this.gravity,
    required this.jumpForce,
  }) : super(
          size: Vector2(100, 100),
          anchor: Anchor.bottomCenter,
          priority: 1,
        );

  final double gravity;
  final double jumpForce;
  double groundY;

  double _velocity = 0;
  bool _wasOnGround = true;

  double _squash = 0;

  double _coyoteTimeLeft = 0;
  double _jumpBufferLeft = 0;

  int _airJumpsLeft = 0;

  late final SpriteAnimation _run;
  late final SpriteAnimation _jump;

  bool get isOnGround => _velocity == 0;

  void requestJump({required double bufferSeconds}) {
    _jumpBufferLeft = bufferSeconds;
    _tryConsumeBufferedJump();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final runFrames = [
      Sprite(await game.images.load('hero/run_1.png')),
      Sprite(await game.images.load('hero/run_2.png')),
      Sprite(await game.images.load('hero/run_3.png')),
    ];

    _run = SpriteAnimation.spriteList(runFrames, stepTime: 0.10);
    _jump = SpriteAnimation.spriteList(
      [Sprite(await game.images.load('hero/jump.png'))],
      stepTime: 1,
    );

    animation = _run;

    position = Vector2(game.size.x * 0.25, groundY);

    // Forgiving hitbox: smaller than the sprite, centered on the torso/legs.
    add(
      RectangleHitbox.relative(
        Vector2(0.52, 0.74),
        parentSize: size,
        position: Vector2(size.x * 0.24, size.y * 0.18),
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    _velocity += gravity * dt;
    y += _velocity * dt;

    if (y >= groundY) {
      y = groundY;
      _velocity = 0;
    }

    final onGroundNow = isOnGround;
    if (onGroundNow) {
      _coyoteTimeLeft = 0;
    } else {
      _coyoteTimeLeft = (_coyoteTimeLeft - dt).clamp(0.0, 10.0);
    }

    if (_jumpBufferLeft > 0) {
      _jumpBufferLeft = (_jumpBufferLeft - dt).clamp(0.0, 10.0);
      _tryConsumeBufferedJump();
    }
    if (!onGroundNow) {
      animation = _jump;
    } else {
      animation = _run;
    }

    if (!_wasOnGround && onGroundNow) {
      _squash = 1.0;
      game.spawnLandingDust(Vector2(x, groundY));
    }

    if (_wasOnGround && !onGroundNow) {
      // Start coyote time window when leaving ground.
      _coyoteTimeLeft = game.coyoteTimeSeconds;
    }
    _wasOnGround = onGroundNow;

    // Squash/stretch animation.
    if (!onGroundNow) {
      // Stretch while airborne.
      scale = Vector2(0.96, 1.06);
    } else {
      if (_squash > 0) {
        _squash = (_squash - dt * 6).clamp(0.0, 1.0);
        final s = 1.0 + _squash * 0.10;
        final t = 1.0 - _squash * 0.08;
        scale = Vector2(s, t);
      } else {
        scale = Vector2.all(1.0);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    // Ground shadow in local space. Since anchor is bottomCenter, ground is at y=size.y.
    final heightAboveGround = (groundY - y).clamp(0.0, 260.0);
    final squash = (1.0 - (heightAboveGround / 260.0)).clamp(0.35, 1.0);

    final shadowWidth = size.x * (0.70 * squash + 0.18);
    final shadowHeight = size.y * 0.13 * squash;

    final shadowPaint = Paint()..color = const Color(0xFF000000).withValues(alpha: 0.22);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y),
        width: shadowWidth,
        height: shadowHeight,
      ),
      shadowPaint,
    );

    super.render(canvas);
  }

  void jump() {
    if (isOnGround) {
      _velocity = jumpForce;
      _airJumpsLeft = game.doubleJumpActive ? 1 : 0;
      return;
    }

    if (_airJumpsLeft > 0) {
      _airJumpsLeft -= 1;
      _velocity = jumpForce * 0.9;
    }
  }

  void _tryConsumeBufferedJump() {
    if (_jumpBufferLeft <= 0) return;

    if (isOnGround) {
      _jumpBufferLeft = 0;
      jump();
      return;
    }

    // Coyote jump (short grace after stepping off ground).
    if (_coyoteTimeLeft > 0) {
      _jumpBufferLeft = 0;
      _coyoteTimeLeft = 0;
      _velocity = jumpForce;
      _airJumpsLeft = game.doubleJumpActive ? 1 : 0;
    }
  }

  void reset({required double newGroundY}) {
    groundY = newGroundY;
    _velocity = 0;
    _wasOnGround = true;
    _airJumpsLeft = 0;
    position = Vector2(game.size.x * 0.25, groundY);
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (other is ObstacleComponent) {
      // Shield consumes the hit once.
      final hitPoint = intersectionPoints.isNotEmpty
          ? intersectionPoints.first
          : Vector2(x, y);

      if (game.tryConsumeShield(hitPoint)) {
        other.removeFromParent();
        return;
      }

      game.gameOver();
    }
  }
}
