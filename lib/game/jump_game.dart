import 'dart:async';
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_controller.dart';
import 'components/bush_layer.dart';
import 'components/cloud.dart';
import 'components/coin.dart';
import 'components/foreground_layer.dart';
import 'components/ground.dart';
import 'components/hills_layer.dart';
import 'components/obstacle.dart';
import 'components/player.dart';
import 'components/power_up.dart';
import 'components/sky_gradient.dart';
import 'components/trail.dart';

enum DifficultyMode { easy, normal, hard }

DifficultyMode _difficultyFromString(String? v) {
  switch (v) {
    case 'easy':
      return DifficultyMode.easy;
    case 'hard':
      return DifficultyMode.hard;
    case 'normal':
    default:
      return DifficultyMode.normal;
  }
}

String _difficultyToString(DifficultyMode d) {
  switch (d) {
    case DifficultyMode.easy:
      return 'easy';
    case DifficultyMode.hard:
      return 'hard';
    case DifficultyMode.normal:
      return 'normal';
  }
}

class JumpGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  JumpGame();

  final ValueNotifier<int> uiTick = ValueNotifier<int>(0);

  final Random _random = Random();

  // Camera-ish effects (purely visual)
  double _runTime = 0;
  double _shakeT = 0;
  double _shakeDuration = 0;
  double _shakeIntensity = 0;
  Vector2 _cameraOffset = Vector2.zero();

  double _streakTimer = 0;

  // Game feel
  final double coyoteTimeSeconds = 0.12;
  final double jumpBufferSeconds = 0.12;
  double _hitStopLeft = 0;

  // Patterns/events
  final List<_PendingSpawn> _pendingSpawns = <_PendingSpawn>[];
  double _eventTimer = 0;

  // Spacing fairness
  double _lastGroundObstacleWidth = 0;

  late PlayerComponent _player;

  Vector2 get playerCenter => _player.absoluteCenter;

  double _groundY = 0;

  double get groundY => _groundY;
  double get scrollSpeed => _scrollSpeed;

  // Tuning
  final double _gravity = 1400;
  final double _jumpForce = -750;

  double _scrollSpeed = 320;
  double _spawnInterval = 1.35;
  double _spawnTimer = 0;

  double _coinSpawnTimer = 0;
  double _coinSpawnInterval = 1.0;

  // Score
  int score = 0;
  int coins = 0;
  int bankCoins = 0;
  int highScore = 0;
  int bestCombo = 0;

  int combo = 0;
  int multiplier = 1;
  double _comboGrace = 0;
  double _scoreAcc = 0;
  late final TextComponent _scoreText;

  // Power-ups
  bool shieldActive = false;
  double _shieldTimer = 0;

  bool slowMoActive = false;
  double _slowMoTimer = 0;

  bool doubleJumpActive = false;
  double _doubleJumpTimer = 0;

  bool magnetActive = false;
  double _magnetTimer = 0;

  // Optional background sprite.
  SpriteComponent? _bgSprite;

  SkyGradientComponent? _sky;
  GroundComponent? _ground;
  TrailComponent? _trail;

  bool _isGameOver = false;
  bool _started = false;
  bool _userPaused = false;

  // Audio settings (persisted)
  bool muted = false;
  bool sfxEnabled = true;
  bool musicEnabled = true;
  double sfxVolume = 0.7;
  double musicVolume = 0.35;

  // Difficulty (persisted)
  DifficultyMode difficulty = DifficultyMode.normal;

  String get difficultyLabel {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 'Easy';
      case DifficultyMode.normal:
        return 'Normal';
      case DifficultyMode.hard:
        return 'Hard';
    }
  }

  // Cosmetics (persisted)
  String playerSkin = 'classic';
  String trailStyle = 'none';
  String groundTheme = 'green';

  Color get playerTint {
    switch (playerSkin) {
      case 'neon':
        return const Color(0xFF00E5FF);
      case 'sunset':
        return const Color(0xFFFF6D00);
      case 'shadow':
        return const Color(0xFFB39DDB);
      default:
        return Colors.white;
    }
  }

  Color get trailColor {
    switch (trailStyle) {
      case 'neon':
        return const Color(0xFF00E5FF);
      case 'gold':
        return const Color(0xFFFFD54F);
      case 'purple':
        return const Color(0xFFB388FF);
      default:
        return Colors.transparent;
    }
  }

  void _notifyUi() {
    // Force Flutter overlays to rebuild when needed.
    uiTick.value = (uiTick.value + 1) & 0x7fffffff;
  }

  final AudioController audio = AudioController();
  SharedPreferences? _prefs;

  @override
  Color backgroundColor() => const Color(0xFF071D2E);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _prefs = await SharedPreferences.getInstance();
    bankCoins = _prefs?.getInt('bankCoins') ?? 0;
    highScore = _prefs?.getInt('highScore') ?? 0;
    bestCombo = _prefs?.getInt('bestCombo') ?? 0;

    muted = _prefs?.getBool('muted') ?? false;
    sfxEnabled = _prefs?.getBool('sfxEnabled') ?? true;
    musicEnabled = _prefs?.getBool('musicEnabled') ?? true;
    sfxVolume = _prefs?.getDouble('sfxVolume') ?? 0.7;
    musicVolume = _prefs?.getDouble('musicVolume') ?? 0.35;

    difficulty = _difficultyFromString(_prefs?.getString('difficulty'));

    playerSkin = _prefs?.getString('playerSkin') ?? 'classic';
    trailStyle = _prefs?.getString('trailStyle') ?? 'none';
    groundTheme = _prefs?.getString('groundTheme') ?? 'green';

    await audio.init();
    audio.applySettings(
      muted: muted,
      sfxEnabled: sfxEnabled,
      musicEnabled: musicEnabled,
      sfxVolume: sfxVolume,
      musicVolume: musicVolume,
    );

    _groundY = size.y - 140;

    // Apply difficulty defaults before starting.
    _applyDifficultyToTuning(resetTimers: true);

    // Sky background.
    _sky = SkyGradientComponent(priority: -200);
    add(_sky!);

    // Optional sprite background (if you add it).
    await _tryLoadBackgroundSprite();

    // Parallax-ish scenery.
    add(
      HillsLayerComponent(
        speedMultiplier: 0.06,
        color: const Color(0xFF5BB7FF).withValues(alpha: 0.28),
        baselineOffset: 210,
        minRadius: 170,
        maxRadius: 290,
        hillCount: 5,
        priority: -6,
      ),
    );
    add(
      HillsLayerComponent(
        speedMultiplier: 0.12,
        color: const Color(0xFF3777C8),
        baselineOffset: 160,
        minRadius: 130,
        maxRadius: 220,
        hillCount: 6,
        priority: -4,
      ),
    );
    add(
      HillsLayerComponent(
        speedMultiplier: 0.22,
        color: const Color(0xFF2E63AA),
        baselineOffset: 120,
        minRadius: 90,
        maxRadius: 160,
        hillCount: 7,
        priority: -3,
      ),
    );
    add(BushLayerComponent(speedMultiplier: 0.6, priority: -2));

    // Ground plane.
    _ground = GroundComponent(groundY: _groundY, priority: -1);
    add(_ground!);

    // Foreground silhouettes.
    add(ForegroundLayerComponent(speedMultiplier: 1.25, priority: 7));

    // Background clouds.
    for (int i = 0; i < 6; i++) {
      final depth = 0.25 + _random.nextDouble() * 0.75; // 0..1, closer = larger/faster
      final cloudW = (75 + _random.nextDouble() * 85) * (0.65 + depth * 0.65);
      final cloudH = (28 + _random.nextDouble() * 26) * (0.65 + depth * 0.65);
      add(
        CloudComponent(
          random: _random,
          depth: depth,
          speed: 18 + _random.nextDouble() * 55,
          position: Vector2(
            _random.nextDouble() * size.x,
            20 + _random.nextDouble() * (size.y * 0.35),
          ),
          size: Vector2(cloudW, cloudH),
        ),
      );
    }

    // Player.
    _player = PlayerComponent(
      groundY: _groundY,
      gravity: _gravity,
      jumpForce: _jumpForce,
    );
    add(_player);

    _applyCosmeticsToPlayer();

    _trail = TrailComponent(target: _player, color: trailColor, enabled: trailStyle != 'none');
    add(_trail!);

    // HUD.
    _scoreText = TextComponent(
      text: 'Score: 0  •  Coins: 0',
      position: Vector2(12, 12),
      anchor: Anchor.topLeft,
      priority: 10,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          shadows: [
            Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
      ),
    );
    add(_scoreText);

    _syncHud();
    _notifyUi();

    // Show HUD and start screen.
    overlays.add('start');

    // Pause until the user starts (helps web audio permissions too).
    pauseEngine();
  }

  void setDifficulty(DifficultyMode mode) {
    difficulty = mode;
    _prefs?.setString('difficulty', _difficultyToString(difficulty));
    _applyDifficultyToTuning(resetTimers: false);
    _notifyUi();
  }

  void _applyDifficultyToTuning({required bool resetTimers}) {
    if (resetTimers) {
      _scrollSpeed = _initialScrollSpeed;
      _spawnInterval = _initialSpawnInterval;
      _coinSpawnInterval = _initialCoinSpawnInterval;
      _spawnTimer = 0;
      _coinSpawnTimer = 0;
    }
  }

  double get _initialScrollSpeed {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 300;
      case DifficultyMode.normal:
        return 320;
      case DifficultyMode.hard:
        return 350;
    }
  }

  double get _initialSpawnInterval {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 1.55;
      case DifficultyMode.normal:
        return 1.35;
      case DifficultyMode.hard:
        return 1.15;
    }
  }

  double get _initialCoinSpawnInterval {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 0.95;
      case DifficultyMode.normal:
        return 1.0;
      case DifficultyMode.hard:
        return 1.10;
    }
  }

  double get _minSpawnInterval {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 0.95;
      case DifficultyMode.normal:
        return 0.80;
      case DifficultyMode.hard:
        return 0.72;
    }
  }

  double get _scrollAccel {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 2.2;
      case DifficultyMode.normal:
        return 3.0;
      case DifficultyMode.hard:
        return 3.7;
    }
  }

  double get _spawnTightenPerSecond {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 0.0045;
      case DifficultyMode.normal:
        return 0.0060;
      case DifficultyMode.hard:
        return 0.0072;
    }
  }

  double get _powerUpChancePerSecond {
    switch (difficulty) {
      case DifficultyMode.easy:
        return 0.0042;
      case DifficultyMode.normal:
        return 0.0035;
      case DifficultyMode.hard:
        return 0.0028;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _groundY = size.y - 140;
    if (isLoaded) {
      _player.reset(newGroundY: _groundY);
      _ground?.groundY = _groundY;
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_isGameOver) return;

    if (!_started) {
      startGame();
      return;
    }

    _player.requestJump(bufferSeconds: jumpBufferSeconds);
    audio.playJump();
  }

  void startGame() {
    if (_started) return;
    _started = true;
    overlays.remove('start');
    overlays.add('hud');
    resumeEngine();
    // Start music after a user gesture.
    unawaited(audio.startMusic());
    _notifyUi();
  }

  void openShop() {
    overlays.remove('start');
    overlays.add('shop');
    pauseEngine();
    _notifyUi();
  }

  void closeShop() {
    overlays.remove('shop');
    overlays.add('start');
    pauseEngine();
    _notifyUi();
  }

  void buyOrEquip({required String itemId, required int cost}) {
    // If already owned, just equip.
    final ownedKey = 'owned:$itemId';
    final owned = _prefs?.getBool(ownedKey) ?? false;
    if (!owned) {
      if (bankCoins < cost) return;
      bankCoins -= cost;
      _prefs?.setInt('bankCoins', bankCoins);
      _prefs?.setBool(ownedKey, true);
    }

    // Equip.
    if (itemId.startsWith('skin:')) {
      playerSkin = itemId.substring('skin:'.length);
      _prefs?.setString('playerSkin', playerSkin);
      _applyCosmeticsToPlayer();
    } else if (itemId.startsWith('trail:')) {
      trailStyle = itemId.substring('trail:'.length);
      _prefs?.setString('trailStyle', trailStyle);
    } else if (itemId.startsWith('ground:')) {
      groundTheme = itemId.substring('ground:'.length);
      _prefs?.setString('groundTheme', groundTheme);
    }

    _notifyUi();
  }

  bool isOwned(String itemId) => (_prefs?.getBool('owned:$itemId') ?? false);

  void openSettings() {
    overlays.add('settings');
    pauseEngine();
    _notifyUi();
  }

  void closeSettings() {
    overlays.remove('settings');
    if (!_isGameOver && _started && !_userPaused) {
      resumeEngine();
    }
    _notifyUi();
  }

  void pauseGame() {
    if (!_started || _isGameOver || _userPaused) return;
    _userPaused = true;
    overlays.remove('hud');
    overlays.add('pause');
    pauseEngine();
    _notifyUi();
  }

  void resumeFromPause() {
    if (!_userPaused) return;
    _userPaused = false;
    overlays.remove('pause');
    if (!overlays.isActive('settings') && !_isGameOver && _started) {
      overlays.add('hud');
      resumeEngine();
    }
    _notifyUi();
  }

  void setMuted(bool value) {
    muted = value;
    _prefs?.setBool('muted', muted);
    audio.setMuted(muted);
    _syncHud();
    _notifyUi();
  }

  void setSfxEnabled(bool value) {
    sfxEnabled = value;
    _prefs?.setBool('sfxEnabled', sfxEnabled);
    audio.setSfxEnabled(sfxEnabled);
    _syncHud();
    _notifyUi();
  }

  void setMusicEnabled(bool value) {
    musicEnabled = value;
    _prefs?.setBool('musicEnabled', musicEnabled);
    audio.setMusicEnabled(musicEnabled);
    if (musicEnabled && _started && !muted) {
      unawaited(audio.startMusic());
    }
    _syncHud();
    _notifyUi();
  }

  void setSfxVolume(double value) {
    sfxVolume = value.clamp(0.0, 1.0);
    _prefs?.setDouble('sfxVolume', sfxVolume);
    audio.setSfxVolume(sfxVolume);
    _syncHud();
    _notifyUi();
  }

  void setMusicVolume(double value) {
    musicVolume = value.clamp(0.0, 1.0);
    _prefs?.setDouble('musicVolume', musicVolume);
    audio.setMusicVolume(musicVolume);
    _syncHud();
    _notifyUi();
  }

  @override
  void update(double dt) {
    if (_isGameOver) {
      super.update(dt);
      return;
    }

    if (_hitStopLeft > 0) {
      _hitStopLeft -= dt;
      _runTime += dt;
      _tickCamera(dt);
      super.update(0);
      return;
    }

    // Power-up timers.
    _tickPowerUps(dt);

    // Spawn queued pattern pieces.
    if (_pendingSpawns.isNotEmpty) {
      for (final p in _pendingSpawns) {
        p.t -= dt;
      }
      final ready = _pendingSpawns.where((p) => p.t <= 0).toList();
      _pendingSpawns.removeWhere((p) => p.t <= 0);
      for (final r in ready) {
        r.spawn();
      }
    }

    // Periodic event.
    _eventTimer += dt;
    if (_eventTimer >= 26) {
      _eventTimer = 0;
      if (_random.nextDouble() < 0.75) {
        _spawnCoinShower();
      }
    }

    // Increase difficulty slowly.
    final speedFactor = slowMoActive ? 0.55 : 1.0;
    _scrollSpeed += _scrollAccel * dt;
    _spawnInterval = max(_minSpawnInterval, _spawnInterval - _spawnTightenPerSecond * dt);
    _coinSpawnInterval = max(0.65, _coinSpawnInterval - 0.004 * dt);

    // Keep obstacle spacing fair: enforce a minimum *distance* between spawns.
    // As speed increases, the time can shrink, but the gap in pixels stays reasonable.
    _spawnInterval = max(
      _spawnInterval,
      _delayForGapPx(_minGroundEdgeGapPx() + _lastGroundObstacleWidth),
    );

    // Combo grace countdown.
    if (_comboGrace > 0) {
      _comboGrace -= dt;
      if (_comboGrace <= 0) {
        _resetCombo();
      }
    }

    // Score.
    _scoreAcc += dt * 10;
    final newScore = _scoreAcc.floor();
    if (newScore != score) {
      score = newScore;
      _syncHud();
    }

    // Spawn obstacles.
    _spawnTimer += dt;
    // Don't start a new pattern while a previous pattern is still unfolding.
    if (_pendingSpawns.isEmpty && _spawnTimer >= _spawnInterval) {
      _spawnTimer = 0;
      _spawnObstaclePattern();

      // If the pattern scheduled extra pieces, ensure the next pattern can't overlap it.
      if (_pendingSpawns.isNotEmpty) {
        final maxT = _pendingSpawns
            .map((p) => p.t)
            .fold<double>(0.0, (a, b) => max(a, b));
        _spawnTimer = -maxT;
      }
    }

    // Spawn occasional free-floating coins.
    _coinSpawnTimer += dt;
    if (_coinSpawnTimer >= _coinSpawnInterval) {
      _coinSpawnTimer = 0;
      if (_random.nextDouble() < 0.55) {
        _spawnCoin(floating: true);
      }
    }

    // Spawn power-ups rarely.
    if (_random.nextDouble() < _powerUpChancePerSecond * dt) {
      _spawnPowerUp();
    }

    // Apply slow-mo by scaling update speed for spawned objects (by passing speedFactor).
    // We keep engine dt the same; scroll speed passed into components is scaled.
    _applySpeedFactorToWorld(speedFactor);

    _runTime += dt;

    // Day/night cycle.
    final cycle = (sin(_runTime * 0.035) * 0.5 + 0.5);
    if (_sky != null) {
      _sky!.cycle = cycle;
    }
    _tickCamera(dt);
    _maybeSpawnSpeedStreaks(dt);

    super.update(dt);
  }

  void _hitStop({required double seconds}) {
    _hitStopLeft = max(_hitStopLeft, seconds);
  }

  void _kickShake({required double intensity, required double duration}) {
    _shakeIntensity = max(_shakeIntensity, intensity);
    _shakeDuration = max(_shakeDuration, duration);
    _shakeT = _shakeDuration;
  }

  void _tickCamera(double dt) {
    // Bob only while actively playing.
    final bob = (_started && !_isGameOver)
        ? sin(_runTime * 7.0) * 1.2 + sin(_runTime * 13.0) * 0.5
        : 0.0;

    double sx = 0;
    double sy = 0;
    if (_shakeT > 0) {
      _shakeT -= dt;
      final t = (_shakeDuration - _shakeT).clamp(0.0, _shakeDuration);
      final decay = 1.0 - (t / max(0.0001, _shakeDuration));
      final amp = _shakeIntensity * decay;
      sx = (_random.nextDouble() - 0.5) * 2 * amp;
      sy = (_random.nextDouble() - 0.5) * 2 * amp;
      if (_shakeT <= 0) {
        _shakeIntensity = 0;
        _shakeDuration = 0;
      }
    }

    _cameraOffset = Vector2(sx, bob + sy);
  }

  void _maybeSpawnSpeedStreaks(double dt) {
    if (!_started || _isGameOver) return;
    if (_scrollSpeed < 380) return;

    _streakTimer += dt;
    if (_streakTimer < 0.18) return;
    _streakTimer = 0;

    // A couple of faint streak particles for speed.
    final count = 2 + _random.nextInt(3);
    for (int i = 0; i < count; i++) {
      final y = 40 + _random.nextDouble() * (_groundY - 140);
      final len = 18 + _random.nextDouble() * 30;
      final thickness = 1.0 + _random.nextDouble() * 1.5;
      final paint = Paint()..color = Colors.white.withValues(alpha: 0.10);
      add(
        ParticleSystemComponent(
          priority: 6,
          particle: TranslatedParticle(
            offset: Vector2(size.x + 20, y),
            child: AcceleratedParticle(
              speed: Vector2(-720 - _random.nextDouble() * 520, 0),
              acceleration: Vector2.zero(),
              lifespan: 0.25 + _random.nextDouble() * 0.20,
              child: ComputedParticle(
                renderer: (canvas, particle) {
                  final rect = Rect.fromLTWH(0, 0, len, thickness);
                  canvas.drawRRect(
                    RRect.fromRectAndRadius(rect, const Radius.circular(6)),
                    paint,
                  );
                },
              ),
            ),
          ),
        ),
      );
    }
  }

  void _applySpeedFactorToWorld(double factor) {
    // Instead of changing dt, we adjust scroll speed used for new spawns.
    // Existing components already use their own speed value, so slow-mo affects future spawns.
    // For a stronger effect, we also gently damp the base scroll speed while active.
    if (slowMoActive) {
      _scrollSpeed = max(220, _scrollSpeed * 0.995);
    }
  }

  void _spawnObstacle() {
    final r = _random.nextDouble();

    late final ObstacleKind kind;
    late final double w;
    late final double h;
    double? yOverride;

    if (r < 0.45) {
      kind = ObstacleKind.cactus;
      w = 22 + _random.nextDouble() * 20;
      h = min(70 + _random.nextDouble() * 110, _maxCactusHeightPx());
    } else if (r < 0.82) {
      kind = ObstacleKind.rock;
      w = 34 + _random.nextDouble() * 34;
      h = 38 + _random.nextDouble() * 45;
    } else {
      kind = ObstacleKind.bird;
      w = 55 + _random.nextDouble() * 40;
      h = 26 + _random.nextDouble() * 18;
      yOverride = _groundY - (75 + _random.nextDouble() * 85);
    }

    add(
      ObstacleComponent(
        speed: _scrollSpeed * (slowMoActive ? 0.55 : 1.0),
        kind: kind,
        groundY: _groundY,
        yOverride: yOverride,
        position: Vector2(size.x + 30, _groundY),
        size: Vector2(w, h),
      ),
    );

    if (kind != ObstacleKind.bird) {
      _lastGroundObstacleWidth = w;
    }

    // Often spawn a coin near an obstacle for risk/reward.
    if (_random.nextDouble() < 0.6) {
      _spawnCoin(floating: false);
    }
  }

  void _spawnGroundObstacle() {
    final r = _random.nextDouble();

    late final ObstacleKind kind;
    late final double w;
    late final double h;

    if (r < 0.58) {
      kind = ObstacleKind.cactus;
      w = 22 + _random.nextDouble() * 20;
      h = min(70 + _random.nextDouble() * 110, _maxCactusHeightPx());
    } else {
      kind = ObstacleKind.rock;
      w = 34 + _random.nextDouble() * 34;
      h = 38 + _random.nextDouble() * 45;
    }

    add(
      ObstacleComponent(
        speed: _scrollSpeed * (slowMoActive ? 0.55 : 1.0),
        kind: kind,
        groundY: _groundY,
        position: Vector2(size.x + 30, _groundY),
        size: Vector2(w, h),
      ),
    );

    _lastGroundObstacleWidth = w;

    if (_random.nextDouble() < 0.55) {
      _spawnCoin(floating: false);
    }
  }

  double _effectiveScrollSpeed() {
    return _scrollSpeed * (slowMoActive ? 0.55 : 1.0);
  }

  double _delayForGapPx(double gapPx) {
    // Convert a desired horizontal separation into a timer delay.
    final v = _effectiveScrollSpeed().clamp(140.0, 2000.0);
    return (gapPx / v).clamp(0.10, 2.50);
  }

  double _maxJumpHeightPx() {
    // Approx peak height for a ballistic jump: v^2 / (2g)
    return (_jumpForce * _jumpForce) / (2 * _gravity);
  }

  double _maxCactusHeightPx() {
    // Keep some safety margin for reaction time and collision box.
    final margin = switch (difficulty) {
      DifficultyMode.easy => 70.0,
      DifficultyMode.normal => 60.0,
      DifficultyMode.hard => 50.0,
    };
    final safe = _maxJumpHeightPx() - margin;
    final maxCap = switch (difficulty) {
      DifficultyMode.easy => 130.0,
      DifficultyMode.normal => 140.0,
      DifficultyMode.hard => 150.0,
    };
    return safe.clamp(95.0, maxCap);
  }

  double _minGroundEdgeGapPx() {
    // Edge-to-edge gap between consecutive ground obstacles.
    // This is tuned for jump buffering + coyote time, but keeps things fair at high speed.
    switch (difficulty) {
      case DifficultyMode.easy:
        return 320.0;
      case DifficultyMode.normal:
        return 280.0;
      case DifficultyMode.hard:
        return 250.0;
    }
  }

  void _spawnObstaclePattern() {
    final roll = _random.nextDouble();

    if (roll < 0.55) {
      _spawnObstacle();
      return;
    }

    if (roll < 0.78) {
      // Double ground obstacles.
      _spawnGroundObstacle();
      final gap = _minGroundEdgeGapPx() + _lastGroundObstacleWidth + (60 + _random.nextDouble() * 80);
      _pendingSpawns.add(_PendingSpawn(_delayForGapPx(gap), _spawnGroundObstacle));
      return;
    }

    if (roll < 0.92) {
      // Bird + ground combo.
      final requiredClearance = _maxJumpHeightPx() + _player.size.y + 26;
      // Only do this combo if we can place the bird safely above the player's peak jump.
      if (_groundY - requiredClearance < 40) {
        _spawnGroundObstacle();
        final gap = 230 + _random.nextDouble() * 90;
        _pendingSpawns.add(_PendingSpawn(_delayForGapPx(gap), _spawnGroundObstacle));
        return;
      }

      final birdBottomY = (_groundY - (requiredClearance + 10 + _random.nextDouble() * 60))
          .clamp(20.0, _groundY - 200);
      _spawnBird(y: birdBottomY);

      final gap = _minGroundEdgeGapPx() + _lastGroundObstacleWidth + (140 + _random.nextDouble() * 140);
      _pendingSpawns.add(_PendingSpawn(_delayForGapPx(gap), _spawnGroundObstacle));
      return;
    }

    // Triple wave.
    _spawnGroundObstacle();
    final gap1 = _minGroundEdgeGapPx() + _lastGroundObstacleWidth + (40 + _random.nextDouble() * 80);
    final gap2 = gap1 + _minGroundEdgeGapPx() + (40 + _random.nextDouble() * 120);
    _pendingSpawns.add(_PendingSpawn(_delayForGapPx(gap1), _spawnGroundObstacle));
    _pendingSpawns.add(_PendingSpawn(_delayForGapPx(gap2), _spawnGroundObstacle));
  }

  void _spawnBird({required double y}) {
    final w = 55 + _random.nextDouble() * 40;
    final h = 26 + _random.nextDouble() * 18;
    add(
      ObstacleComponent(
        speed: _scrollSpeed * (slowMoActive ? 0.55 : 1.0),
        kind: ObstacleKind.bird,
        groundY: _groundY,
        yOverride: y,
        position: Vector2(size.x + 30, _groundY),
        size: Vector2(w, h),
      ),
    );
  }

  void _spawnCoin({required bool floating}) {
    final radius = 10 + _random.nextDouble() * 6;

    final y = floating
        ? (_groundY - (90 + _random.nextDouble() * 120))
        : (_groundY - (65 + _random.nextDouble() * 85));

    add(
      CoinComponent(
        speed: _scrollSpeed * (floating ? 0.9 : 1.0) * (slowMoActive ? 0.55 : 1.0),
        position: Vector2(size.x + 60 + _random.nextDouble() * 140, y),
        radius: radius,
        groundY: _groundY,
      ),
    );
  }

  void _syncHud() {
    final pu = <String>[];
    if (shieldActive) pu.add('Shield');
    if (slowMoActive) pu.add('Slow');
    if (doubleJumpActive) pu.add('2xJump');
    if (magnetActive) pu.add('Magnet');
    final puText = pu.isEmpty ? '' : '  •  ${pu.join(' / ')}';

    final audioText = muted
      ? 'Muted'
      : '${sfxEnabled ? 'SFX' : 'NoSFX'} / ${musicEnabled ? 'Music' : 'NoMusic'}';

    _scoreText.text =
      'Score: $score  •  Coins: $coins  •  x$multiplier  •  Best: $highScore  •  $audioText$puText';
  }

  void collectCoin(Vector2 worldPosition) {
    coins += 1;
    bankCoins += 1;
    _prefs?.setInt('bankCoins', bankCoins);

    _bumpCombo();

    // Small score bump, scaled by multiplier.
    score += 5 * multiplier;
    _scoreAcc = score.toDouble();
    _syncHud();

    audio.playCoin();
    _spawnCoinSparkle(worldPosition);
  }

  void _bumpCombo() {
    combo += 1;
    bestCombo = max(bestCombo, combo);
    _comboGrace = 2.2; // keep combo alive for a short time

    // Multiplier grows at milestones.
    if (combo >= 20) {
      multiplier = 4;
    } else if (combo >= 12) {
      multiplier = 3;
    } else if (combo >= 6) {
      multiplier = 2;
    } else {
      multiplier = 1;
    }
  }

  void _resetCombo() {
    combo = 0;
    multiplier = 1;
    _syncHud();
  }

  void _spawnCoinSparkle(Vector2 worldPosition) {
    final paint = Paint()..color = const Color(0xFFFFF3C4);
    add(
      ParticleSystemComponent(
        position: worldPosition.clone(),
        priority: 9,
        particle: Particle.generate(
          count: 16,
          lifespan: 0.35,
          generator: (i) {
            final angle = _random.nextDouble() * pi * 2;
            final speed = 70 + _random.nextDouble() * 150;
            return AcceleratedParticle(
              speed: Vector2(cos(angle), sin(angle)) * speed,
              acceleration: Vector2(0, 180),
              child: CircleParticle(
                radius: 1.8 + _random.nextDouble() * 1.8,
                paint: paint,
              ),
            );
          },
        ),
      ),
    );
  }

  void spawnLandingDust(Vector2 worldPosition) {
    _kickShake(intensity: 2.0, duration: 0.10);
    _hitStop(seconds: 0.02);
    final paint = Paint()..color = const Color(0xFFE8F7E3).withValues(alpha: 0.8);
    add(
      ParticleSystemComponent(
        position: worldPosition + Vector2(0, -6),
        priority: 8,
        particle: Particle.generate(
          count: 14,
          lifespan: 0.4,
          generator: (i) {
            final vx = (_random.nextDouble() - 0.5) * 220;
            final vy = -60 - _random.nextDouble() * 160;
            return AcceleratedParticle(
              speed: Vector2(vx, vy),
              acceleration: Vector2(0, 520),
              child: CircleParticle(
                radius: 1.6 + _random.nextDouble() * 2.2,
                paint: paint,
              ),
            );
          },
        ),
      ),
    );
  }

  void _spawnPowerUp() {
    final typeRoll = _random.nextDouble();
    final PowerUpType type;
    if (typeRoll < 0.28) {
      type = PowerUpType.shield;
    } else if (typeRoll < 0.56) {
      type = PowerUpType.slowMo;
    } else if (typeRoll < 0.84) {
      type = PowerUpType.doubleJump;
    } else {
      type = PowerUpType.magnet;
    }

    add(
      PowerUpComponent(
        type: type,
        speed: _scrollSpeed * (slowMoActive ? 0.55 : 1.0),
        position: Vector2(
          size.x + 120 + _random.nextDouble() * 240,
          _groundY - (120 + _random.nextDouble() * 160),
        ),
        size: 42,
        groundY: _groundY,
        priority: 0,
      ),
    );
  }

  void activatePowerUp(PowerUpType type, Vector2 worldPosition) {
    switch (type) {
      case PowerUpType.shield:
        shieldActive = true;
        _shieldTimer = 8.5;
        break;
      case PowerUpType.slowMo:
        slowMoActive = true;
        _slowMoTimer = 6.0;
        break;
      case PowerUpType.doubleJump:
        doubleJumpActive = true;
        _doubleJumpTimer = 10.0;
        break;
      case PowerUpType.magnet:
        magnetActive = true;
        _magnetTimer = 8.0;
        break;
    }

    _syncHud();

    // A little sparkle for pickup.
    _spawnCoinSparkle(worldPosition);
  }

  void _tickPowerUps(double dt) {
    if (shieldActive) {
      _shieldTimer -= dt;
      if (_shieldTimer <= 0) {
        shieldActive = false;
        _shieldTimer = 0;
        _syncHud();
      }
    }
    if (slowMoActive) {
      _slowMoTimer -= dt;
      if (_slowMoTimer <= 0) {
        slowMoActive = false;
        _slowMoTimer = 0;
        _syncHud();
      }
    }
    if (doubleJumpActive) {
      _doubleJumpTimer -= dt;
      if (_doubleJumpTimer <= 0) {
        doubleJumpActive = false;
        _doubleJumpTimer = 0;
        _syncHud();
      }
    }

    if (magnetActive) {
      _magnetTimer -= dt;
      if (_magnetTimer <= 0) {
        magnetActive = false;
        _magnetTimer = 0;
        _syncHud();
      }
    }
  }

  bool tryConsumeShield(Vector2 hitPosition) {
    if (!shieldActive) return false;
    shieldActive = false;
    _shieldTimer = 0;
    audio.playHit();
    _kickShake(intensity: 7.0, duration: 0.18);
    _hitStop(seconds: 0.07);
    _spawnCoinSparkle(hitPosition);
    _resetCombo();
    _syncHud();
    return true;
  }

  void gameOver() {
    if (_isGameOver) return;
    _isGameOver = true;

    audio.playHit();
    _kickShake(intensity: 10.0, duration: 0.28);
    _hitStop(seconds: 0.10);

    if (score > highScore) {
      highScore = score;
      _prefs?.setInt('highScore', highScore);
    }
    if (bestCombo > (_prefs?.getInt('bestCombo') ?? 0)) {
      _prefs?.setInt('bestCombo', bestCombo);
    }

    pauseEngine();
    _pendingSpawns.clear();
    overlays.remove('hud');
    overlays.add('gameOver');
    _notifyUi();
  }

  void reset() {
    // Remove obstacles.
    for (final c in children.whereType<ObstacleComponent>().toList()) {
      c.removeFromParent();
    }

    // Remove coins.
    for (final c in children.whereType<CoinComponent>().toList()) {
      c.removeFromParent();
    }

    // Remove power-ups.
    for (final c in children.whereType<PowerUpComponent>().toList()) {
      c.removeFromParent();
    }

    // Remove any active particles.
    for (final c in children.whereType<ParticleSystemComponent>().toList()) {
      c.removeFromParent();
    }

    _isGameOver = false;

    _pendingSpawns.clear();
    _eventTimer = 0;
    _lastGroundObstacleWidth = 0;

    _applyDifficultyToTuning(resetTimers: true);

    shieldActive = false;
    slowMoActive = false;
    doubleJumpActive = false;
    magnetActive = false;
    _shieldTimer = 0;
    _slowMoTimer = 0;
    _doubleJumpTimer = 0;
    _magnetTimer = 0;

    combo = 0;
    multiplier = 1;
    _comboGrace = 0;

    score = 0;
    _scoreAcc = 0;
    coins = 0;
    _syncHud();

    _player.reset(newGroundY: _groundY);
    _ground?.groundY = _groundY;

    overlays.remove('gameOver');

    // If user paused earlier, keep paused overlay. Otherwise resume gameplay HUD.
    if (_started && !_userPaused && !overlays.isActive('settings')) {
      overlays.add('hud');
    }
    resumeEngine();
    _notifyUi();
  }

  void _applyCosmeticsToPlayer() {
    // Tint sprites to simulate skins without new assets.
    if (playerTint == Colors.white) {
      _player.paint = Paint();
      return;
    }
    _player.paint = Paint()
      ..colorFilter = ColorFilter.mode(playerTint.withValues(alpha: 0.70), BlendMode.modulate);

    if (_trail != null) {
      _trail!
        ..color = trailColor
        ..enabled = trailStyle != 'none';
    }
  }

  void _spawnCoinShower() {
    final count = 8 + _random.nextInt(7);
    for (int i = 0; i < count; i++) {
      _pendingSpawns.add(
        _PendingSpawn(
          i * 0.06,
          () {
            _spawnCoin(floating: true);
          },
        ),
      );
    }
  }

  Future<void> _tryLoadBackgroundSprite() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets();
      if (!assets.contains('assets/images/backgrounds/sky.png')) {
        return;
      }

      final img = await images.load('backgrounds/sky.png');
      _bgSprite = SpriteComponent(
        sprite: Sprite(img),
        size: size.clone(),
        position: Vector2.zero(),
        anchor: Anchor.topLeft,
        priority: -10,
      );
      add(_bgSprite!);
    } catch (_) {
      // Optional asset; ignore.
    }
  }

  @override
  void render(Canvas canvas) {
    // Apply a subtle camera offset for depth/impact.
    canvas.save();
    canvas.translate(_cameraOffset.x, _cameraOffset.y);
    super.render(canvas);
    canvas.restore();
  }
}

class _PendingSpawn {
  _PendingSpawn(this.t, this.spawn);

  double t;
  final void Function() spawn;
}
