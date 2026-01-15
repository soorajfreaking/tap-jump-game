import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/input.dart';
import 'package:flutter/material.dart';

import 'player.dart';

class TapJumpGame extends FlameGame with TapDetector {
  late Player player;
  late double groundY;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    print('✅ TapJumpGame onLoad called');

    groundY = size.y - 140;

    // 🔥 FORCE ADD PLAYER AFTER SIZE IS READY
    player = Player(groundY: groundY)
      ..position = Vector2(size.x * 0.25, groundY);

    add(player);

    print('✅ Player added to game');
  }

  @override
  void render(Canvas canvas) {
    // SKY
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Paint()..color = const Color(0xFF4FA3F7),
    );

    // GROUND
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.x, size.y - groundY),
      Paint()..color = const Color(0xFF6AB04C),
    );

    super.render(canvas);
  }

  @override
  void onTap() {
    player.jump();
  }
}