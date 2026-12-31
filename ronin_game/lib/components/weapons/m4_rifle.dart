import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import 'bullet_pool.dart';

enum ReloadStage { none, magOut, magIn, boltRelease }

/// M4 Rifle weapon component: 30-round mag, staged 1.5s reload, rifle-butt melee,
/// and Project Zomboid-style movement/turn spread mechanics.
class M4Rifle extends Component {
  M4Rifle({required this.bulletPool});

  final BulletPool bulletPool;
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

  bool isReloading = false;
  double _reloadTimer = 0;
  ReloadStage reloadStage = ReloadStage.none;

  double _meleeCooldownTimer = 0;
  double _meleeFlashTimer = 0;
  double _muzzleFlashTimer = 0;
  double _turnBloomTimer = 0;
  final Vector2 _lastShotOrigin = Vector2.zero();
  final Vector2 _lastShotDir = Vector2(1, 0);
  final Vector2 _prevAimDir = Vector2(1, 0);

  double get reloadProgress =>
      isReloading ? (_reloadTimer / GameConfig.m4ReloadDuration).clamp(0.0, 1.0) : 0.0;

  bool get canMelee => _meleeCooldownTimer <= 0;
  bool get isMeleeing => _meleeFlashTimer > 0;
  List<Sprite>? _muzzleFrames;

  @override
  Future<void> onLoad() async {
    final g = findGame();
    if (g != null) {
      try {
        final img = await g.images.load('sprites/effects/muzzle_flash.png');
        _muzzleFrames = List<Sprite>.generate(
          4,
          (i) => Sprite(
            img,
            srcPosition: Vector2(i * 64.0, 0),
            srcSize: Vector2.all(64),
          ),
          growable: false,
        );
      } catch (_) {}
    }
  }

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
    if (_lastShotDir.length2 > 0) _lastShotDir.normalize();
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
    if (_muzzleFlashTimer > 0) _muzzleFlashTimer -= dt;
    if (_turnBloomTimer > 0) {
      _turnBloomTimer = (_turnBloomTimer - dt).clamp(0.0, GameConfig.m4TurnBloomDuration);
    }

    // Zomboid turn-stability check: wide turns (>60 deg) add brief aim bloom
    if (facing.length2 > 0) {
      final dot = (_prevAimDir.x * facing.x + _prevAimDir.y * facing.y).clamp(-1.0, 1.0);
      if (dot < 0.5) {
        _turnBloomTimer = GameConfig.m4TurnBloomDuration;
      }
      _prevAimDir.setFrom(facing);
    }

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
        _fireShot(origin, facing, isMoving: isMoving);
      } else {
        startReload();
      }
    }
  }

  void _fireShot(Vector2 origin, Vector2 facing, {required bool isMoving}) {
    ammoInMag--;
    _fireTimer = GameConfig.m4FireInterval;
    _muzzleFlashTimer = 0.045;

    final dir = facing.clone();
    if (dir.length2 == 0) {
      dir.setValues(1, 0);
    } else {
      dir.normalize();
    }

    // Zomboid-style spread: tight when stationary, wider when moving or mid-turn
    double spread = isMoving
        ? GameConfig.m4MovingSpreadRad
        : GameConfig.m4StationarySpreadRad;
    if (_turnBloomTimer > 0) {
      spread += 0.12 * (_turnBloomTimer / GameConfig.m4TurnBloomDuration);
    }
    if (hasScope) {
      spread *= 0.6;
    }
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

    if (ammoInMag == 0 && reserveAmmo > 0) {
      startReload();
    }
  }

  static final Paint _muzzlePaint = Paint()..color = const Color(0xFFFFF59D);
  static final Paint _aimLinePaint = Paint()
    ..color = const Color(0x3380CBC4)
    ..strokeWidth = 1.0;
  static final Paint _meleePaint = Paint()
    ..color = const Color(0xCC80CBC4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  static final Paint _magPaint = Paint()..color = const Color(0xFF90A4AE);

  /// Renders world-space weapon FX (aim sightline, muzzle flash, rifle-butt arc, reload mag).
  void renderWorldFx(Canvas canvas, Vector2 playerPos, Vector2 aimDir) {
    // Subtle Zomboid-style aim sightline
    if (aimDir.length2 > 0) {
      canvas.drawLine(
        Offset(playerPos.x + aimDir.x * 10, playerPos.y - 6 + aimDir.y * 10),
        Offset(playerPos.x + aimDir.x * 46, playerPos.y - 6 + aimDir.y * 46),
        _aimLinePaint,
      );
    }

    if (_muzzleFlashTimer > 0) {
      final frames = _muzzleFrames;
      if (frames != null && frames.isNotEmpty) {
        final idx = ((0.045 - _muzzleFlashTimer) / 0.012).floor().clamp(0, 3);
        frames[idx].render(
          canvas,
          position: Vector2(_lastShotOrigin.x - 10, _lastShotOrigin.y - 14),
          size: Vector2.all(20),
          overridePaint: Paint()..filterQuality = FilterQuality.none,
        );
      } else {
        canvas.drawCircle(
          Offset(_lastShotOrigin.x, _lastShotOrigin.y - 4),
          3.5,
          _muzzlePaint,
        );
      }
    }

    if (_meleeFlashTimer > 0) {
      final center = Offset(
        playerPos.x + _lastShotDir.x * 12,
        playerPos.y - 4 + _lastShotDir.y * 12,
      );
      canvas.drawCircle(center, GameConfig.m4MeleeRange * 0.45, _meleePaint);
    }

    if (isReloading) {
      final p = reloadProgress;
      double magOffsetY = 0;
      if (reloadStage == ReloadStage.magOut) {
        magOffsetY = (p / 0.34) * 7.0;
      } else if (reloadStage == ReloadStage.magIn) {
        magOffsetY = (1.0 - (p - 0.34) / 0.40) * 7.0;
      } else {
        magOffsetY = -1.5;
      }
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(playerPos.x + 5, playerPos.y - 2 + magOffsetY),
          width: 2.5,
          height: 5,
        ),
        _magPaint,
      );
    }
  }
}
