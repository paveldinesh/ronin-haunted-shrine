import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import 'bullet_pool.dart';

enum ReloadStage { none, magOut, magIn, boltRelease }

/// M4 Rifle weapon component: 30-round mag, staged 1.5s reload, and rifle-butt melee.
class M4Rifle extends Component {
  M4Rifle({required this.bulletPool});

  final BulletPool bulletPool;

  int magSize = GameConfig.m4MagSize;
  int ammoInMag = GameConfig.m4MagSize;
  int reserveAmmo = GameConfig.m4StartingReserveAmmo;
  double damage = GameConfig.m4Damage;
  double bulletRange = GameConfig.m4BulletRange;
  double bulletSpeed = GameConfig.m4BulletSpeed;
  bool hasScope = false;
  bool hasSuppressor = false;

  bool isFiring = false;
  double _fireTimer = 0;

  bool isReloading = false;
  double _reloadTimer = 0;
  ReloadStage reloadStage = ReloadStage.none;

  double _meleeCooldownTimer = 0;
  double _meleeFlashTimer = 0;
  double _muzzleFlashTimer = 0;
  final Vector2 _lastShotOrigin = Vector2.zero();
  final Vector2 _lastShotDir = Vector2(1, 0);

  double get reloadProgress =>
      isReloading ? (_reloadTimer / GameConfig.m4ReloadDuration).clamp(0.0, 1.0) : 0.0;

  bool get canMelee => _meleeCooldownTimer <= 0;

  void startReload() {
    if (isReloading || ammoInMag >= magSize || reserveAmmo <= 0) return;
    isReloading = true;
    _reloadTimer = 0;
    reloadStage = ReloadStage.magOut;
  }

  void cancelReload() {
    if (!isReloading) return;
    isReloading = false;
    _reloadTimer = 0;
    reloadStage = ReloadStage.none;
  }

  /// Triggers a short rifle-butt melee strike in front of [origin] along [facing].
  bool triggerMelee(Vector2 origin, Vector2 facing) {
    if (!canMelee) return false;
    _meleeCooldownTimer = GameConfig.m4MeleeCooldown;
    _meleeFlashTimer = 0.14;
    _lastShotOrigin.setFrom(origin);
    _lastShotDir.setFrom(facing);
    _lastShotDir.normalize();
    return true;
  }

  void updateWeapon(
    double dt, {
    required Vector2 origin,
    required Vector2 facing,
    double reloadSpeedMultiplier = 1.0,
  }) {
    if (_fireTimer > 0) _fireTimer -= dt;
    if (_meleeCooldownTimer > 0) _meleeCooldownTimer -= dt;
    if (_meleeFlashTimer > 0) _meleeFlashTimer -= dt;
    if (_muzzleFlashTimer > 0) _muzzleFlashTimer -= dt;

    if (isReloading) {
      _reloadTimer += dt * reloadSpeedMultiplier;
      final p = reloadProgress;
      if (p < 0.34) {
        reloadStage = ReloadStage.magOut;
      } else if (p < 0.74) {
        reloadStage = ReloadStage.magIn;
      } else {
        reloadStage = ReloadStage.boltRelease;
      }

      if (_reloadTimer >= GameConfig.m4ReloadDuration) {
        final needed = magSize - ammoInMag;
        final loaded = needed < reserveAmmo ? needed : reserveAmmo;
        ammoInMag += loaded;
        reserveAmmo -= loaded;
        isReloading = false;
        _reloadTimer = 0;
        reloadStage = ReloadStage.none;
      }
      return;
    }

    if (isFiring && _fireTimer <= 0) {
      if (ammoInMag > 0) {
        _fireShot(origin, facing);
      } else {
        startReload();
      }
    }
  }

  void _fireShot(Vector2 origin, Vector2 facing) {
    ammoInMag--;
    _fireTimer = GameConfig.m4FireInterval;
    _muzzleFlashTimer = 0.045;

    final dir = facing.clone()..normalize();
    _lastShotDir.setFrom(dir);
    _lastShotOrigin
      ..setFrom(origin)
      ..addScaled(dir, 18);

    bulletPool.spawn(
      origin: _lastShotOrigin,
      direction: dir,
      speed: bulletSpeed,
      range: bulletRange,
      damage: damage,
    );

    if (ammoInMag == 0 && reserveAmmo > 0) {
      startReload();
    }
  }

  static final Paint _muzzlePaint = Paint()..color = const Color(0xFFFFF59D);
  static final Paint _meleePaint = Paint()
    ..color = const Color(0xCC80CBC4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _magPaint = Paint()..color = const Color(0xFF90A4AE);

  /// Renders world-space weapon FX (muzzle flash, rifle-butt arc, reload mag animation).
  void renderWorldFx(Canvas canvas, Vector2 playerPos) {
    if (_muzzleFlashTimer > 0) {
      canvas.drawCircle(
        Offset(_lastShotOrigin.x, _lastShotOrigin.y),
        4.5,
        _muzzlePaint,
      );
    }

    if (_meleeFlashTimer > 0) {
      final center = Offset(
        playerPos.x + _lastShotDir.x * 16,
        playerPos.y + _lastShotDir.y * 16,
      );
      canvas.drawCircle(center, GameConfig.m4MeleeRange * 0.45, _meleePaint);
    }

    // Smooth 3-stage reload visual indicator near the Ronin
    if (isReloading) {
      final p = reloadProgress;
      double magOffsetY = 0;
      if (reloadStage == ReloadStage.magOut) {
        magOffsetY = (p / 0.34) * 10.0;
      } else if (reloadStage == ReloadStage.magIn) {
        magOffsetY = (1.0 - (p - 0.34) / 0.40) * 10.0;
      } else {
        // Bolt release subtle kick
        magOffsetY = -1.5;
      }
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(playerPos.x + 6, playerPos.y + 4 + magOffsetY),
          width: 3,
          height: 7,
        ),
        _magPaint,
      );
    }
  }
}
