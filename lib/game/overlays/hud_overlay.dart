import 'package:flutter/material.dart';

import '../jump_game.dart';

class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final JumpGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: game.uiTick,
      builder: (context, _, __) {
        return SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _IconButton(
                    tooltip: 'Pause',
                    icon: Icons.pause,
                    onPressed: () {
                      game.pauseGame();
                    },
                  ),
                  const SizedBox(width: 8),
                  _IconButton(
                    tooltip: game.muted ? 'Unmute' : 'Mute',
                    icon: game.muted ? Icons.volume_off : Icons.volume_up,
                    onPressed: () {
                      game.setMuted(!game.muted);
                    },
                  ),
                  const SizedBox(width: 8),
                  _IconButton(
                    tooltip: 'Settings',
                    icon: Icons.settings,
                    onPressed: () {
                      game.openSettings();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}
