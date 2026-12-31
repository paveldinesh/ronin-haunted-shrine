/// Centralized configuration for all tunable gameplay, timing, difficulty,
/// and visual parameters in the Ronin Zombie game.
class GameConfig {
  GameConfig._();

  // --- Viewport & Pixel Grid ---
  static const double viewportWidth = 560.0;
  static const double viewportHeight = 315.0;
  static const double tileSize = 28.0;
  static const double characterSize = 44.0;

  // --- World ---
  static const int worldTilesX = 48;
  static const int worldTilesY = 48;
  static double get worldWidth => worldTilesX * tileSize;
  static double get worldHeight => worldTilesY * tileSize;

  // --- Camera ---
  static const double cameraFollowLerp = 8.0;

  // --- Player: Ronin ---
  static const double playerMaxHealth = 100.0;
  static const double playerMoveSpeed = 115.0; // world px/s
  static const double joystickRadius = 46.0;
  static const double joystickDeadzone = 0.12;

  // --- M4 Rifle ---
  static const int m4MagSize = 30;
  static const int m4StartingReserveAmmo = 150;
  static const double m4FireInterval = 0.11; // seconds between shots
  static const double m4ReloadDuration = 1.5; // seconds (mag out, in, bolt)
  static const double m4BulletSpeed = 420.0;
  static const double m4BulletRange = 260.0;
  static const double m4Damage = 25.0;
  static const double m4MeleeRange = 36.0;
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
  static const double zombieBaseSpeed = 42.0;
  static const double zombieBaseHealth = 50.0;
  static const double zombieBaseDamage = 12.0;
  static const double zombieAttackCooldown = 0.9;
  static const double zombieAttackRange = 22.0;
  static const double zombieSeparationRadius = 20.0;
  static const double zombieSeparationForce = 65.0;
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
  static const int maxRainParticles = 140;
  static const double rainRampDuration = 120.0;
}
