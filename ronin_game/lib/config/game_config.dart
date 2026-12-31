/// Centralized configuration for all tunable gameplay, timing, difficulty,
/// and visual parameters in the Ronin Zombie game.
class GameConfig {
  GameConfig._();

  // --- Viewport & Pixel Grid (matches v3 gameplay_config.json) ---
  static const double viewportWidth = 480.0;
  static const double viewportHeight = 270.0;
  static const double tileSize = 32.0;
  static const double characterSize = 32.0;
  static const double zombieSize = 30.0;
  static const double bossSize = 72.0;

  // --- World (matches isometric_shrine_map.json: 53x30, 1672x941) ---
  static const int worldTilesX = 53;
  static const int worldTilesY = 30;
  static const double worldWidth = 1672.0;
  static const double worldHeight = 941.0;

  // --- Camera ---
  static const double cameraFollowLerp = 8.0;

  // --- Player: Ronin ---
  static const double playerMaxHealth = 100.0;
  static const double playerMoveSpeed = 105.0; // world px/s
  static const double joystickRadius = 46.0;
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
  static const double baseDifficulty = 1.0;
  static const double difficultyRampPerMinute = 0.35;
  static const double zombieBaseSpeed = 40.0;
  static const double zombieBaseHealth = 50.0;
  static const double zombieBaseDamage = 12.0;
  static const double zombieAttackCooldown = 0.9;
  static const double zombieAttackRange = 18.0;
  static const double zombieSeparationRadius = 16.0;
  static const double zombieSeparationForce = 60.0;
  static const int maxActiveZombies = 100;

  // --- Drops & Pickups ---
  static const double zombieAmmoDropChance = 0.40;
  static const int ammoDropAmount = 5;
  static const double pickupMagnetRadiusTiles = 2.0;
  static const double pickupMagnetSpeed = 220.0;
  static const double xpPerZombie = 15.0;

  // --- Special Power: Focus Mode ---
  static const int focusKillsRequired = 25;
  static const double focusDuration = 4.0;
  static const double focusWorldTimeScale = 0.30;
  static const double focusPlayerSpeedMultiplier = 1.50;

  // --- Progression & Boss ---
  static const double baseXpToLevel = 75.0;
  static const double xpPerLevelScale = 1.35;
  static const int upgradeExtMagBonus = 10;
  static const double upgradeScopeRangeBonus = 70.0;
  static const double upgradeSuppressorSpeedBonus = 60.0;
  static const double upgradeDamageMultiplier = 1.20;
  static const double upgradeKatanaDistanceBonusTiles = 1.0;
  static const int bossSpawnLevel = 5;
  static const double bossBaseHealth = 1200.0;

  // --- Rain ---
  static const int maxRainParticles = 110;
  static const double rainRampDuration = 180.0;
}
