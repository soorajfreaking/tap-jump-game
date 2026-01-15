import 'package:flutter/material.dart';
import 'package:flame/game.dart';

import 'game/jump_game.dart';
import 'game/overlays/game_over_overlay.dart';
import 'game/overlays/hud_overlay.dart';
import 'game/overlays/pause_overlay.dart';
import 'game/overlays/settings_overlay.dart';
import 'game/overlays/shop_overlay.dart';
import 'game/overlays/start_overlay.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.game});

  final Game? game;

  @override
  Widget build(BuildContext context) {
    final gameToRun = game ?? JumpGame();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: gameToRun is JumpGame
            ? GameWidget<JumpGame>(
                game: gameToRun,
                overlayBuilderMap: {
                  'start': (context, game) => StartOverlay(game: game),
                  'hud': (context, game) => HudOverlay(game: game),
                  'settings': (context, game) => SettingsOverlay(game: game),
                  'shop': (context, game) => ShopOverlay(game: game),
                  'pause': (context, game) => PauseOverlay(game: game),
                  'gameOver': (context, game) => GameOverOverlay(game: game),
                },
              )
            : GameWidget(game: gameToRun),
      ),
    );
  }
}