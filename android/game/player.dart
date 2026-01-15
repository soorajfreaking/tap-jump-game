import 'package:flame/components.dart';
import 'package:flame/game.dart';

class Player extends SpriteAnimationComponent with HasGameRef {
  final double groundY;

  double velocity = 0;
  final double gravity = 1400;
  final double jumpForce = -600;

  Player({required this.groundY})
      : super(
          size: Vector2(100, 100),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // ✅ LOAD INDIVIDUAL FRAMES (CORRECT WAY)
    final runFrames = [
      Sprite(await gameRef.images.load('hero/run_1.png')),
      Sprite(await gameRef.images.load('hero/run_2.png')),
      Sprite(await gameRef.images.load('hero/run_3.png')),
    ];

    final jumpFrame =
        Sprite(await gameRef.images.load('hero/jump.png'));

    final runAnimation = SpriteAnimation.spriteList(
      runFrames,
      stepTime: 0.12,
    );

    final jumpAnimation = SpriteAnimation.spriteList(
      [jumpFrame],
      stepTime: 1,
    );

    animation = runAnimation;

    x = gameRef.size.x * 0.25;
    y = groundY;

    // store animations
    _run = runAnimation;
    _jump = jumpAnimation;
  }

  late SpriteAnimation _run;
  late SpriteAnimation _jump;

  @override
  void update(double dt) {
    super.update(dt);

    velocity += gravity * dt;
    y += velocity * dt;

    if (y >= groundY) {
      y = groundY;
      velocity = 0;
      animation = _run;
    }
  }

  void jump() {
    if (velocity == 0) {
      velocity = jumpForce;
      animation = _jump;
    }
  }
}