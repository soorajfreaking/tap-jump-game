import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

class AudioController {
  bool _enabled = true;
  bool _initialized = false;
  bool _hasJump = false;
  bool _hasCoin = false;
  bool _hasHit = false;
  bool _hasMusic = false;

  bool _muted = false;
  bool _sfxEnabled = true;
  bool _musicEnabled = true;

  double _sfxVolume = 0.7;
  double _musicVolume = 0.35;

  bool get isAvailable => _enabled;
  bool get muted => _muted;
  bool get sfxEnabled => _sfxEnabled;
  bool get musicEnabled => _musicEnabled;
  double get sfxVolume => _sfxVolume;
  double get musicVolume => _musicVolume;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      // FlameAudio expects assets under `assets/audio/`.
      FlameAudio.audioCache.prefix = 'assets/audio/';

      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets();

      _hasJump = assets.contains('assets/audio/jump.wav');
      _hasCoin = assets.contains('assets/audio/coin.wav');
      _hasHit = assets.contains('assets/audio/hit.wav');
      _hasMusic = assets.contains('assets/audio/music.mp3');

      if (!_hasJump && !_hasCoin && !_hasHit && !_hasMusic) {
        _enabled = false;
        return;
      }

      final toPreload = <String>[];
      if (_hasJump) toPreload.add('jump.wav');
      if (_hasCoin) toPreload.add('coin.wav');
      if (_hasHit) toPreload.add('hit.wav');

      if (toPreload.isNotEmpty) {
        await FlameAudio.audioCache.loadAll(toPreload);
      }

      if (_hasMusic) {
        await FlameAudio.audioCache.load('music.mp3');
      }
    } catch (_) {
      _enabled = false;
    }
  }

  void setMuted(bool value) {
    _muted = value;
    if (_muted) {
      FlameAudio.bgm.stop();
    }
  }

  void setSfxEnabled(bool value) {
    _sfxEnabled = value;
  }

  void setMusicEnabled(bool value) {
    _musicEnabled = value;
    if (!_musicEnabled) {
      FlameAudio.bgm.stop();
    }
  }

  void setSfxVolume(double value) {
    _sfxVolume = value.clamp(0.0, 1.0);
  }

  void setMusicVolume(double value) {
    _musicVolume = value.clamp(0.0, 1.0);
    // If currently playing, update volume best-effort.
    try {
      unawaited(FlameAudio.bgm.audioPlayer.setVolume(_musicVolume));
    } catch (_) {
      // Ignore platform differences.
    }
  }

  void applySettings({
    required bool muted,
    required bool sfxEnabled,
    required bool musicEnabled,
    required double sfxVolume,
    required double musicVolume,
  }) {
    _muted = muted;
    _sfxEnabled = sfxEnabled;
    _musicEnabled = musicEnabled;
    _sfxVolume = sfxVolume.clamp(0.0, 1.0);
    _musicVolume = musicVolume.clamp(0.0, 1.0);
  }

  void playJump() {
    if (!_enabled || _muted || !_sfxEnabled || !_hasJump) return;
    try {
      FlameAudio.play('jump.wav', volume: _sfxVolume);
    } catch (_) {
      _hasJump = false;
    }
  }

  void playCoin() {
    if (!_enabled || _muted || !_sfxEnabled || !_hasCoin) return;
    try {
      FlameAudio.play('coin.wav', volume: _sfxVolume);
    } catch (_) {
      _hasCoin = false;
    }
  }

  void playHit() {
    if (!_enabled || _muted || !_sfxEnabled || !_hasHit) return;
    try {
      FlameAudio.play('hit.wav', volume: _sfxVolume);
    } catch (_) {
      _hasHit = false;
    }
  }

  Future<void> startMusic() async {
    if (!_enabled || _muted || !_musicEnabled || !_hasMusic) return;
    try {
      await FlameAudio.bgm.play('music.mp3', volume: _musicVolume);
    } catch (_) {
      _hasMusic = false;
    }
  }

  void stopMusic() {
    if (!_enabled) return;
    FlameAudio.bgm.stop();
  }

  void dispose() {
    if (!_enabled) return;
    FlameAudio.bgm.stop();
  }
}
