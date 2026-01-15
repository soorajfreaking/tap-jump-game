import 'package:flutter/material.dart';

import '../jump_game.dart';

class SettingsOverlay extends StatefulWidget {
  const SettingsOverlay({super.key, required this.game});

  final JumpGame game;

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay> {
  late bool muted;
  late bool sfxEnabled;
  late bool musicEnabled;
  late double sfxVolume;
  late double musicVolume;
  late DifficultyMode difficulty;

  @override
  void initState() {
    super.initState();
    muted = widget.game.muted;
    sfxEnabled = widget.game.sfxEnabled;
    musicEnabled = widget.game.musicEnabled;
    sfxVolume = widget.game.sfxVolume;
    musicVolume = widget.game.musicVolume;
    difficulty = widget.game.difficulty;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            color: const Color(0xFF0F172A),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Settings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          widget.game.closeSettings();
                        },
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    value: muted,
                    onChanged: (v) {
                      setState(() => muted = v);
                      widget.game.setMuted(v);
                    },
                    title: const Text('Mute all', style: TextStyle(color: Colors.white)),
                    subtitle: const Text(
                      'Quickly disable SFX + music',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Difficulty',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ),
                        DropdownButton<DifficultyMode>(
                          value: difficulty,
                          dropdownColor: const Color(0xFF0F172A),
                          style: const TextStyle(color: Colors.white),
                          underline: Container(height: 1, color: Colors.white24),
                          items: const [
                            DropdownMenuItem(
                              value: DifficultyMode.easy,
                              child: Text('Easy'),
                            ),
                            DropdownMenuItem(
                              value: DifficultyMode.normal,
                              child: Text('Normal'),
                            ),
                            DropdownMenuItem(
                              value: DifficultyMode.hard,
                              child: Text('Hard'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => difficulty = v);
                            widget.game.setDifficulty(v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  SwitchListTile(
                    value: sfxEnabled,
                    onChanged: (v) {
                      setState(() => sfxEnabled = v);
                      widget.game.setSfxEnabled(v);
                    },
                    title: const Text('Sound effects', style: TextStyle(color: Colors.white)),
                    subtitle: const Text(
                      'Jump / coin / hit',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                  _SliderRow(
                    label: 'SFX volume',
                    value: sfxVolume,
                    onChanged: (v) {
                      setState(() => sfxVolume = v);
                      widget.game.setSfxVolume(v);
                    },
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    value: musicEnabled,
                    onChanged: (v) {
                      setState(() => musicEnabled = v);
                      widget.game.setMusicEnabled(v);
                    },
                    title: const Text('Music', style: TextStyle(color: Colors.white)),
                    subtitle: const Text(
                      'Background music (if provided)',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                  _SliderRow(
                    label: 'Music volume',
                    value: musicVolume,
                    onChanged: (v) {
                      setState(() => musicVolume = v);
                      widget.game.setMusicVolume(v);
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      widget.game.closeSettings();
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Slider(
            value: value,
            min: 0,
            max: 1,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
