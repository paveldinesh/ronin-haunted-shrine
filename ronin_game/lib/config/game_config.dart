/// Centralized configuration for all tunable gameplay, timing, difficulty,
/// camera, and visual parameters in the Ronin Zombie game.
class GameConfig {
  GameConfig._();

  // --- Viewport & Zoom (viewportHeight is the single zoom control) ---
  static const double viewportWidth = 320.0;
  static const double viewportHeight = 180.0;
  static const double maxViewportWidth = 504.0;
  static const double tileSize = 32.0;
  static const double characterSize = 32.0;
  static const double zombieSize = 30.0;
  static const double bossSize = 96.0;

  // --- World (matches assets/camera_world/world_map.json: 80x50, 2560x1600) ---
  static const int worldTilesX = 80;
  static const int worldTilesY = 50;
  static const double worldWidth = 2560.0;
  static const double worldHeight = 1600.0;

  // --- Camera ---
  static const String cameraMode = 'follow'; // 'follow' or 'sections'
  static const double cameraFollowLerp = 8.0;
  static const double cameraDeadZoneWidth = 40.0;
  static const double cameraDeadZoneHeight = 24.0;
  static const double cameraSectionSlideSeconds = 0.4;
  static const double screenShakeMaxWorldUnits = 3.0;
  static const bool debugCameraOverlayDefault = false;

  // --- Player: Ronin ---
  static const double playerMaxHealth = 100.0;
  static const double playerMoveSpeed = 105.0; // world px/s
  static const double playerTorsoOffsetY = -12.0;
  static const double joystickRadius = 54.0;
  static const double joystickDeadzone = 0.12;

  // --- M4 Rifle & Zomboid Aiming Mechanics ---
  static const int m4MagSize = 30;
  static const int m4StartingReserveAmmo = 150;
  static const double m4FireInterval = 0.11; // seconds between shots
  static const double m4ReloadDuration = 1.5; // seconds (mag out, in, bolt)
  static const double m4BulletSpeed = 420.0;
  static const double m4BulletRange = 260.0;
  static const double m4Damage = 25.0;
  static const double m4StationarySpreadRad = 0.02;
  static const double m4MovingSpreadRad = 0.14;
  static const double m4TurnBloomDuration = 0.45;
  static const double m4MeleeRange = 32.0;
  static const double m4MeleeDamage = 20.0;
  static const double m4MeleeCooldown = 0.45;

  // --- Katana ---
  static const double katanaCooldown = 1.5;
  static const double katanaSliceDistanceTiles = 3.0;
  static const double katanaSliceSpeed = 280.0;
  static const double katanaSliceDamage = 60.0;
  static const double katanaSliceWidth = 18.0;

  // --- Dodge & Roll ---
  static const double dodgeDistanceTiles = 1.0;
  static const double dodgeDuration = 0.2;
  static const double rollDistanceTiles = 2.0;
  static const double rollDuration = 0.5;
  static const double rollInvincibilityDuration = 0.3;
  static const double dodgeDoubleTapWindow = 0.25;
  static const double dodgeCooldown = 1.0;

  // --- Zombies & Difficulty ---
  static const int maxRank = 18;
  static const double baseDifficulty = 1.0;
  static const double difficultyPerRank = 0.22;
  static const double difficultyRampPerMinute = 0.35; // legacy reference; rank drives scaling
  static const double zombieBaseSpeed = 40.0;
  static const double zombieBaseHealth = 50.0;
  static const double zombieBaseDamage = 12.0;
  static const double zombieAttackCooldown = 0.9;
  static const double zombieAttackRange = 18.0;
  static const double zombieSeparationRadius = 22.0;
  static const double zombieSeparationForce = 95.0;
  static const int maxActiveZombies = 100;

  // --- Drops & Pickups ---
  static const double zombieAmmoDropChance = 0.40;
  static const int ammoDropAmount = 5;
  static const double pickupMagnetRadiusTiles = 2.0;
  static const double pickupMagnetSpeed = 220.0;
  static const double xpPerZombie = 15.0;

  // --- Special Power: Bullet Time (Focus Mode) ---
  static const int focusKillsRequired = 25;
  static const int bulletTimeKatanaKillCharge = 3;
  static const double focusDuration = 4.0;
  static const double focusWorldTimeScale = 0.30;
  static const double focusPlayerSpeedMultiplier = 1.50;

  // --- Progression & Boss ---
  static const double baseXpToLevel = 75.0;
  static const double xpPerLevelScale = 1.15;
  static const int upgradeExtMagBonus = 10;
  static const double upgradeScopeRangeBonus = 70.0;
  static const double upgradeSuppressorSpeedBonus = 60.0;
  static const double upgradeDamageMultiplier = 1.20;
  static const double upgradeKatanaDistanceBonusTiles = 1.0;
  static const int bossSpawnLevel = 5;
  static const double bossBaseHealth = 1200.0;
  static const double bossRandomTriggerChance = 0.30;
  static const List<int> guaranteedBossRanks = [5, 10, 15];

  // --- Rain ---
  static const int maxRainParticles = 85;
  static const double rainRampDuration = 180.0;

  // --- Audio Mix & Cooldowns ---
  // Balanced relative to each WAV's measured RMS so ambience stays gentle
  // and combat/weather cues remain enjoyable without distracting the player.
  static const double audioVolumeRain = 0.38;
  static const double audioVolumeLightning = 0.26;
  static const double audioVolumeZombieGrowl = 0.20;
  static const double audioVolumeZombieKilled = 0.28;
  static const double audioVolumeBreathingCalm = 0.14;
  static const double audioVolumeBreathingInjured = 0.26;
  static const double audioVolumeFocusStart = 0.50;
  static const double audioVolumeFocusEnd = 0.45;
  static const double audioVolumeMenuMusic = 0.32;

  static const double zombieGrowlMinInterval = 6.5;
  static const double zombieGrowlMaxInterval = 12.0;
  static const double zombieKilledCooldown = 0.25;
  static const double lightningMinInterval = 26.0;
  static const double lightningMaxInterval = 44.0;
  static const double lightningInitialDelay = 12.0;
  static const double breathingInjuredHealthRatio = 0.45;
}
