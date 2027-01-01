import 'dart:math' as math;

import 'package:flame_audio/flame_audio.dart';
import '../config/game_config.dart';

/// Coordinates all game sound effects and looping ambience with balanced
/// volume levels, cooldowns, and pause/menu lifecycle handling.
class GameAudio {
  GameAudio({math.Random? rng, this.enabled = true}) : _rng = rng ?? math.Random();

  final math.Random _rng;
  final bool enabled;

  AudioPlayer? _rainPlayer;
  AudioPlayer? _breathingPlayer;
  AudioPlayer? _lightningPlayer;
  AudioPlayer? _menuPlayer;

  bool _rainPlaying = false;
  bool _breathingPlaying = false;
  bool _menuPlaying = false;
  double _currentBreathingVolume = GameConfig.audioVolumeBreathingCalm;

  double _zombieKilledCooldown = 0;
  double _zombieGrowlTimer = 4.0;
  double _lightningTimer = GameConfig.lightningInitialDelay;
  bool _initialized = false;

  /// Initializes audio cache prefix and preloads short SFX.
  Future<void> init() async {
    if (_initialized || !enabled) return;
    _initialized = true;
    try {
      FlameAudio.audioCache.prefix = 'assets/audio/';
      await FlameAudio.audioCache.loadAll([
        'focus_start.wav',
        'focus_end.wav',
        'zombie_growl.wav',
        'zombie_killed.wav',
      ]);
    } catch (_) {
      // Ignore audio initialization errors in headless unit tests.
    }
  }

  /// Steps ambient rain, lightning, breathing, and zombie growl timers
  /// during active gameplay.
  void update(
    double dt, {
    required bool isGameplayActive,
    required bool rainEnabled,
    required int activeZombieCount,
    required double playerHealthRatio,
  }) {
    if (!isGameplayActive) {
      pauseLoops();
      return;
    }

    if (_zombieKilledCooldown > 0) {
      _zombieKilledCooldown = (_zombieKilledCooldown - dt).clamp(0.0, 10.0);
    }

    // Rain ambience loop
    if (rainEnabled) {
      _ensureRainPlaying();
      _lightningTimer -= dt;
      if (_lightningTimer <= 0) {
        _lightningTimer = _randomRange(
          GameConfig.lightningMinInterval,
          GameConfig.lightningMaxInterval,
        );
        playLightning();
      }
    } else {
      stopRainAndLightning();
    }

    // Subtle character breathing (soft when calm, slightly louder when injured)
    if (playerHealthRatio > 0) {
      final targetVol = playerHealthRatio <= GameConfig.breathingInjuredHealthRatio
          ? GameConfig.audioVolumeBreathingInjured
          : GameConfig.audioVolumeBreathingCalm;
      _ensureBreathingPlaying(targetVol);
    } else {
      _stopBreathing();
    }

    // Periodic zombie growl when zombies are active
    if (activeZombieCount > 0) {
      _zombieGrowlTimer -= dt;
      if (_zombieGrowlTimer <= 0) {
        _zombieGrowlTimer = _randomRange(
          GameConfig.zombieGrowlMinInterval,
          GameConfig.zombieGrowlMaxInterval,
        );
        playZombieGrowl();
      }
    }
  }

  void playFocusStart() {
    _playOneShot('focus_start.wav', GameConfig.audioVolumeFocusStart);
  }

  void playFocusEnd() {
    _playOneShot('focus_end.wav', GameConfig.audioVolumeFocusEnd);
  }

  void playZombieKilled() {
    if (_zombieKilledCooldown > 0) return;
    _zombieKilledCooldown = GameConfig.zombieKilledCooldown;
    _playOneShot('zombie_killed.wav', GameConfig.audioVolumeZombieKilled);
  }

  void playZombieGrowl() {
    // Slight volume variation keeps repeated growls natural and non-fatiguing.
    final jitter = 0.85 + _rng.nextDouble() * 0.25;
    _playOneShot(
      'zombie_growl.wav',
      (GameConfig.audioVolumeZombieGrowl * jitter).clamp(0.0, 1.0),
    );
  }

  void playLightning() {
    if (!enabled) return;
    try {
      _lightningPlayer ??= AudioPlayer();
      _lightningPlayer!.setReleaseMode(ReleaseMode.stop).catchError((_) {});
      _lightningPlayer!.setVolume(GameConfig.audioVolumeLightning).catchError((_) {});
      _lightningPlayer!.play(AssetSource('audio/lightning_strike.wav')).catchError((_) {});
    } catch (_) {
      // Ignore audio errors in headless unit tests.
    }
  }

  void pauseLoops() {
    try {
      if (_rainPlaying) {
        _rainPlayer?.pause().catchError((_) {});
        _rainPlaying = false;
      }
      if (_breathingPlaying) {
        _breathingPlayer?.pause().catchError((_) {});
        _breathingPlaying = false;
      }
      _lightningPlayer?.pause().catchError((_) {});
    } catch (_) {}
  }

  void stopRainAndLightning() {
    try {
      if (_rainPlaying || _rainPlayer != null) {
        _rainPlayer?.stop().catchError((_) {});
        _rainPlaying = false;
      }
      _lightningPlayer?.stop().catchError((_) {});
    } catch (_) {}
  }

  void resetForNewRun() {
    _zombieKilledCooldown = 0;
    _zombieGrowlTimer = 3.5;
    _lightningTimer = GameConfig.lightningInitialDelay;
    try {
      _lightningPlayer?.stop().catchError((_) {});
    } catch (_) {}
  }

  void dispose() {
    try {
      _rainPlayer?.dispose().catchError((_) {});
      _breathingPlayer?.dispose().catchError((_) {});
      _lightningPlayer?.dispose().catchError((_) {});
      _menuPlayer?.dispose().catchError((_) {});
    } catch (_) {}
  }

  /// Plays or pauses the looping main menu music.
  void updateMenuMusic({required bool shouldPlay}) {
    if (!enabled) return;
    if (shouldPlay) {
      if (_menuPlaying) return;
      _menuPlaying = true;
      try {
        if (_menuPlayer == null) {
          _menuPlayer = AudioPlayer();
          _menuPlayer!.setReleaseMode(ReleaseMode.loop).catchError((_) {});
          _menuPlayer!.setVolume(GameConfig.audioVolumeMenuMusic).catchError((_) {});
          _menuPlayer!.play(AssetSource('audio/menu_music.mp3')).catchError((_) {});
        } else {
          _menuPlayer!.setVolume(GameConfig.audioVolumeMenuMusic).catchError((_) {});
          _menuPlayer!.resume().catchError((_) {});
        }
      } catch (_) {}
    } else {
      if (!_menuPlaying) return;
      _menuPlaying = false;
      try {
        _menuPlayer?.pause().catchError((_) {});
      } catch (_) {}
    }
  }

  void _ensureRainPlaying() {
    if (!enabled || _rainPlaying) return;
    _rainPlaying = true;
    try {
      if (_rainPlayer == null) {
        _rainPlayer = AudioPlayer();
        _rainPlayer!.setReleaseMode(ReleaseMode.loop).catchError((_) {});
        _rainPlayer!.setVolume(GameConfig.audioVolumeRain).catchError((_) {});
        _rainPlayer!.play(AssetSource('audio/rain_ambience.wav')).catchError((_) {});
      } else {
        _rainPlayer!.setVolume(GameConfig.audioVolumeRain).catchError((_) {});
        _rainPlayer!.resume().catchError((_) {});
      }
    } catch (_) {}
  }

  void _ensureBreathingPlaying(double volume) {
    if (!enabled) return;
    try {
      if (_breathingPlayer == null) {
        _breathingPlayer = AudioPlayer();
        _breathingPlayer!.setReleaseMode(ReleaseMode.loop).catchError((_) {});
        _currentBreathingVolume = volume;
        _breathingPlayer!.setVolume(volume).catchError((_) {});
        _breathingPlayer!.play(AssetSource('audio/character_breathing.wav')).catchError((_) {});
        _breathingPlaying = true;
        return;
      }
      if ((_currentBreathingVolume - volume).abs() > 0.01) {
        _currentBreathingVolume = volume;
        _breathingPlayer!.setVolume(volume).catchError((_) {});
      }
      if (!_breathingPlaying) {
        _breathingPlaying = true;
        _breathingPlayer!.resume().catchError((_) {});
      }
    } catch (_) {}
  }

  void _stopBreathing() {
    if (!_breathingPlaying) return;
    _breathingPlaying = false;
    try {
      _breathingPlayer?.stop().catchError((_) {});
    } catch (_) {}
  }

  void _playOneShot(String file, double volume) {
    if (!enabled) return;
    try {
      FlameAudio.play(file, volume: volume).catchError((_) => AudioPlayer());
    } catch (_) {
      // Ignore audio errors in headless unit tests.
    }
  }

  double _randomRange(double min, double max) =>
      min + _rng.nextDouble() * (max - min);
}
