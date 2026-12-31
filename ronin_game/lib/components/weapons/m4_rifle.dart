import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../effects/vfx_system.dart';
import 'bullet_pool.dart';

enum ReloadStage { none, magOut, magIn, boltRelease }

/// M4 Rifle weapon component: 30-round mag, staged 1.5s reload, rifle-butt melee,
/// Project Zomboid-style spread, and synchronized V4 VFX events.
class M4Rifle extends Component {
  M4Rifle({required this.bulletPool, this.vfx});

  final BulletPool bulletPool;
  final VfxSystem? vfx;
  final math.Random _rng = math.Random();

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
  int _shotCount = 0;

  bool isReloading = false;
  double _reloadTimer = 0;
  int _reloadEventFlags = 0; // bitmask: 1=magOut, 2=magIn, 4=bolt
  ReloadStage reloadStage = ReloadStage.none;

  double _meleeCooldownTimer = 0;
  double _meleeFlashTimer = 0;
  final Vector2 _lastShotOrigin = Vector2.zero();
  final Vector2 _lastShotDir = Vector2(1, 0);
  final Vector2 _prevAimDir = Vector2(1, 0);

  double get reloadProgress =>
      isReloading ? (_reloadTimer / GameConfig.m4ReloadDuration).clamp(0.0, 1.0) : 0.0;

  bool get canMelee => _meleeCooldownTimer <= 0;
  bool get isMeleeing => _meleeFlashTimer > 0;

  void startReload() {
    if (isReloading || ammoInMag >= magSize || reserveAmmo <= 0) return;
    isReloading = true;
    _reloadTimer = 0;
    _reloadEventFlags = 0;
    reloadStage = ReloadStage.magOut;
  }

  void cancelReload() {
    if (!isReloading) return;
    isReloading = false;
    _reloadTimer = 0;
    _reloadEventFlags = 0;
    reloadStage = ReloadStage.none;
  }

  bool triggerMelee(Vector2 origin, Vector2 facing) {
    if (!canMelee) return false;
    _meleeCooldownTimer = GameConfig.m4MeleeCooldown;
    _meleeFlashTimer = 0.14;
    _lastShotOrigin.setFrom(origin);
    _lastShotDir.setFrom(facing);
    if (_lastShotDir.length2 > 0) _lastShotDir.normalize();

    vfx?.spawn(
      'm4/rifle_butt',
      position: Vector2(origin.x + _lastShotDir.x * 12, origin.y - 6 + _lastShotDir.y * 12),
      displaySize: 32,
      angle: math.atan2(_lastShotDir.y, _lastShotDir.x),
      priority: VfxPriority.playerCombat,
      usePlayerTime: true,
    );
    return true;
  }

  void updateWeapon(
    double dt, {
    required Vector2 origin,
    required Vector2 facing,
    bool isMoving = false,
    double reloadSpeedMultiplier = 1.0,
  }) {
    if (_fireTimer > 0) _fireTimer -= dt;
    if (_meleeCooldownTimer > 0) _meleeCooldownTimer -= dt;
    if (_meleeFlashTimer > 0) _meleeFlashTimer -= dt;
    if (_turnBloomTimer > 0) {
      _turnBloomTimer = (_turnBloomTimer - dt).clamp(0.0, GameConfig.m4TurnBloomDuration);
    }

    if (facing.length2 > 0) {
      final dot = (_prevAimDir.x * facing.x + _prevAimDir.y * facing.y).clamp(-1.0, 1.0);
      if (dot < 0.5) {
        _turnBloomTimer = GameConfig.m4TurnBloomDuration;
      }
      _prevAimDir.setFrom(facing);
    }

    if (isReloading) {
      _reloadTimer += dt * reloadSpeedMultiplier;
      final ms = _reloadTimer * 1000.0;
      if (ms >= 375 && (_reloadEventFlags & 1) == 0) {
        _reloadEventFlags |= 1;
        vfx?.spawn(
          'm4/empty_magazine',
          position: Vector2(origin.x, origin.y - 4),
          displaySize: 20,
          priority: VfxPriority.playerCombat,
          usePlayerTime: true,
        );
      }
      if (ms >= 750 && (_reloadEventFlags & 2) == 0) {
        _reloadEventFlags |= 2;
        vfx?.spawn(
          'm4/mag_insert_glint',
          position: Vector2(origin.x, origin.y - 6),
          displaySize: 18,
          priority: VfxPriority.playerCombat,
          usePlayerTime: true,
        );
      }
      if (ms >= 1125 && (_reloadEventFlags & 4) == 0) {
        _reloadEventFlags |= 4;
        vfx?.spawn(
          'm4/bolt_release',
          position: Vector2(origin.x + 4, origin.y - 8),
          displaySize: 18,
          priority: VfxPriority.playerCombat,
          usePlayerTime: true,
        );
      }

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
        _reloadEventFlags = 0;
        reloadStage = ReloadStage.none;
        vfx?.spawn(
          'm4/reload_ready',
          position: Vector2(origin.x, origin.y - 10),
          displaySize: 22,
          priority: VfxPriority.playerCombat,
          usePlayerTime: true,
        );
      }
      return;
    }

    if (isFiring && _fireTimer <= 0) {
      if (ammoInMag > 0) {
        _fireShot(origin, facing, isMoving: isMoving);
      } else {
        startReload();
      }
    }
  }

  double _turnBloomTimer = 0;

  void _fireShot(Vector2 origin, Vector2 facing, {required bool isMoving}) {
    ammoInMag--;
    _shotCount++;
    _fireTimer = GameConfig.m4FireInterval;

    final dir = facing.clone();
    if (dir.length2 == 0) {
      dir.setValues(1, 0);
    } else {
      dir.normalize();
    }

    double spread = isMoving
        ? GameConfig.m4MovingSpreadRad
        : GameConfig.m4StationarySpreadRad;
    if (_turnBloomTimer > 0) {
      spread += 0.12 * (_turnBloomTimer / GameConfig.m4TurnBloomDuration);
    }
    if (hasScope) spread *= 0.6;
    final jitter = (_rng.nextDouble() * 2 - 1) * spread;
    dir.rotate(jitter);

    _lastShotDir.setFrom(dir);
    _lastShotOrigin
      ..setFrom(origin)
      ..addScaled(dir, 12);

    bulletPool.spawn(
      origin: _lastShotOrigin,
      direction: dir,
      speed: bulletSpeed,
      range: bulletRange,
      damage: damage,
    );

    final shotAngle = math.atan2(dir.y, dir.x);
    final muzzlePos = Vector2(_lastShotOrigin.x, _lastShotOrigin.y - 6);
    if (hasSuppressor) {
      vfx?.spawn(
        'm4/suppressor_flash',
        position: muzzlePos,
        displaySize: 18,
        angle: shotAngle,
        opacity: 0.55,
        priority: VfxPriority.playerCombat,
      );
    } else {
      vfx?.spawn(
        'm4/muzzle_flash',
        position: muzzlePos,
        displaySize: 26,
        angle: shotAngle,
        priority: VfxPriority.playerCombat,
      );
    }

    vfx?.spawn(
      'm4/ejected_casing',
      position: Vector2(origin.x, origin.y - 8),
      displaySize: 18,
      priority: VfxPriority.ambient,
    );

    if (_shotCount % 3 == 0) {
      vfx?.spawn(
        'm4/barrel_smoke',
        position: muzzlePos,
        displaySize: 22,
        priority: VfxPriority.ambient,
      );
    }
    vfx?.triggerShake(0.7, 0.045);

    if (ammoInMag == 0 && reserveAmmo > 0) {
      startReload();
    }
  }

  static final Paint _aimLinePaint = Paint()
    ..color = const Color(0x3380CBC4)
    ..strokeWidth = 1.0;

  /// Renders subtle Zomboid-style aim sightline.
  void renderWorldFx(Canvas canvas, Vector2 playerPos, Vector2 aimDir) {
    if (aimDir.length2 > 0) {
      canvas.drawLine(
        Offset(playerPos.x + aimDir.x * 10, playerPos.y - 6 + aimDir.y * 10),
        Offset(playerPos.x + aimDir.x * 46, playerPos.y - 6 + aimDir.y * 46),
        _aimLinePaint,
      );
    }
  }
}
