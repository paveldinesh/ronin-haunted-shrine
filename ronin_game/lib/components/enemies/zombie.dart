import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../world/flow_field.dart';
import '../effects/vfx_system.dart';
import '../weapons/sword_catalog.dart';

enum ZombieAnimState { idle, walk, attack, hit, death }

enum ZombieType {
  standard,
  runner,
  shielded,
  spitter,
  brute,
  lanternWraith,
}

/// Pooled Zombie enemy supporting 6 distinct enemy types and shared animations.
class Zombie extends SpriteAnimationComponent with HasGameReference {
  Zombie({required this.id})
      : super(
          size: Vector2.all(GameConfig.zombieSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final int id;
  ZombieType type = ZombieType.standard;
  bool active = false;
  bool hasShield = false;
  bool _isDying = false;
  double _dyingTimer = 0;
  double health = GameConfig.zombieBaseHealth;
  double maxHealth = GameConfig.zombieBaseHealth;
  double speed = GameConfig.zombieBaseSpeed;
  double attackDamage = GameConfig.zombieBaseDamage;
  double _attackCooldown = 0;
  double _attackAnimTimer = 0;
  double _pendingAttackTimer = 0;
  double _pendingAttackDamage = 0;
  double _hitFlashTimer = 0;
  double _hurtAnimTimer = 0;
  double _burnTimer = 0;
  double _burnDps = 0;
  double _slowTimer = 0;
  double _stunTimer = 0;

  final Vector2 _flowDir = Vector2.zero();
  final Vector2 _sepForce = Vector2.zero();

  Map<ZombieType, Map<ZombieAnimState, SpriteAnimation>>? _allBanks;
  Map<ZombieAnimState, SpriteAnimation>? _animBank;
  ZombieAnimState _state = ZombieAnimState.walk;
  bool _facingLeft = false;

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xAAFFFFFF), BlendMode.srcATop);
  static final Paint _shieldBlockPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xAA4DD0E1), BlendMode.srcATop);
  static final Paint _shadowPaint = Paint()..color = const Color(0x66040D10);

  bool get isAlive => active && !_isDying;
  bool get isFlying => type == ZombieType.lanternWraith;

  VfxSystem? _vfx;

  void bindSharedAnimations(
    Map<ZombieType, Map<ZombieAnimState, SpriteAnimation>> allBanks,
    VfxSystem? vfx,
  ) {
    _allBanks = allBanks;
    _animBank = allBanks[ZombieType.standard];
    _vfx = vfx;
    animation = _animBank?[ZombieAnimState.walk];
    paint = _normalPaint;
  }

  @override
  Future<void> onLoad() async {
    paint = _normalPaint;
  }

  void spawn({
    required Vector2 spawnPos,
    required double difficulty,
    ZombieType zombieType = ZombieType.standard,
    double? speedJitter,
  }) {
    type = zombieType;
    position.setFrom(spawnPos);
    hasShield = zombieType == ZombieType.shielded;

    final double hpMult;
    final double spdMult;
    final double dmgMult;
    final double spriteSize;

    switch (zombieType) {
      case ZombieType.standard:
        hpMult = 1.0;
        spdMult = 1.0;
        dmgMult = 1.0;
        spriteSize = GameConfig.zombieSize;
      case ZombieType.runner:
        hpMult = 0.55;
        spdMult = speedJitter ?? (1.55 + math.Random().nextDouble() * 0.50);
        dmgMult = 0.85;
        spriteSize = GameConfig.zombieSize * 0.96;
      case ZombieType.shielded:
        hpMult = 1.30;
        spdMult = 0.85;
        dmgMult = 1.15;
        spriteSize = GameConfig.zombieSize * 1.04;
      case ZombieType.spitter:
        hpMult = 0.85;
        spdMult = 0.90;
        dmgMult = 0.85;
        spriteSize = GameConfig.zombieSize;
      case ZombieType.brute:
        hpMult = 2.80;
        spdMult = 0.68;
        dmgMult = 1.75;
        spriteSize = GameConfig.zombieSize * 1.40;
      case ZombieType.lanternWraith:
        hpMult = 0.80;
        spdMult = 1.25;
        dmgMult = 0.95;
        spriteSize = GameConfig.zombieSize;
    }

    size.setAll(spriteSize);
    maxHealth = GameConfig.zombieBaseHealth * difficulty * hpMult;
    health = maxHealth;
    speed = GameConfig.zombieBaseSpeed *
        (1.0 + (difficulty - 1.0) * 0.18) *
        spdMult;
    attackDamage = GameConfig.zombieBaseDamage * dmgMult;

    _attackCooldown = 0;
    _attackAnimTimer = 0;
    _pendingAttackTimer = 0;
    _pendingAttackDamage = 0;
    _hitFlashTimer = 0;
    _hurtAnimTimer = 0;
    _burnTimer = 0;
    _burnDps = 0;
    _slowTimer = 0;
    _stunTimer = 0;
    _isDying = false;
    _dyingTimer = 0;
    _facingLeft = false;
    scale.x = 1.0;
    _state = ZombieAnimState.walk;
    _animBank = _allBanks?[zombieType] ?? _allBanks?[ZombieType.standard];
    if (_animBank != null) {
      animation = _animBank![ZombieAnimState.walk];
    }
    active = true;
    priority = position.y.toInt();
    animationTicker?.update(id * 0.13 + math.Random().nextDouble() * 0.5);
    _vfx?.spawn(
      'combat/zombie_spawn',
      position: position,
      displaySize: 28,
      priority: VfxPriority.ambient,
    );
  }

  void deactivate() {
    active = false;
    _isDying = false;
    hasShield = false;
  }

  /// Applies [dmg] to the zombie. If [fromKatana] is true, breaks shields
  /// and applies [swordPower] status effects.
  /// Returns `true` if this hit killed the zombie.
  bool takeDamage(
    double dmg, {
    bool fromKatana = false,
    SwordPower swordPower = SwordPower.none,
  }) {
    if (!isAlive) return false;

    if (fromKatana) {
      switch (swordPower) {
        case SwordPower.fireBurn:
          _burnTimer = 3.0;
          _burnDps = 6.0;
        case SwordPower.frostSlow:
          _slowTimer = 3.0;
        case SwordPower.venomDot:
          _burnTimer = 3.0;
          _burnDps = 5.0;
        case SwordPower.lightningStun:
          _stunTimer = 0.65;
        case SwordPower.none:
        case SwordPower.crimsonLifesteal:
        case SwordPower.heavyCleave:
        case SwordPower.spiritSwift:
          break;
      }
    }

    if (hasShield) {
      if (fromKatana) {
        hasShield = false;
        _hitFlashTimer = 0.12;
        _hurtAnimTimer = 0.30;
        _vfx?.spawn(
          'combat/zombie_hit',
          position: Vector2(position.x, position.y - 6),
          displaySize: 26,
          priority: VfxPriority.enemyCombat,
        );
        dmg *= 0.5;
      } else {
        _hitFlashTimer = 0.08;
        paint = _shieldBlockPaint;
        return false;
      }
    }

    health -= dmg;
    _hitFlashTimer = 0.10;
    paint = _flashPaint;
    if (health <= 0) {
      _isDying = true;
      _dyingTimer = 1.0;
      _setAnim(ZombieAnimState.death);
      _vfx?.spawn(
        'combat/zombie_death',
        position: Vector2(position.x, position.y - 4),
        displaySize: 28,
        priority: VfxPriority.enemyCombat,
      );
      return true;
    }
    _hurtAnimTimer = 0.25;
    _vfx?.spawn(
      'combat/zombie_hit',
      position: Vector2(position.x, position.y - 6),
      displaySize: 22,
      priority: VfxPriority.enemyCombat,
    );
    return false;
  }

  void stepZombie(
    double dt, {
    required Vector2 playerPos,
    required FlowField flowField,
    required List<Zombie> allZombies,
    required void Function(double dmg) onAttackPlayer,
    void Function(Vector2 origin, Vector2 target, double dmg)? onSpit,
    Vector2? flareLurePos,
  }) {
    if (!active) return;

    if (_isDying) {
      _dyingTimer -= dt;
      if (_dyingTimer <= 0) {
        deactivate();
      }
      return;
    }

    if (_attackCooldown > 0) _attackCooldown -= dt;
    if (_attackAnimTimer > 0) _attackAnimTimer -= dt;
    if (_hurtAnimTimer > 0) _hurtAnimTimer -= dt;
    if (_pendingAttackTimer > 0) {
      _pendingAttackTimer -= dt;
      if (_pendingAttackTimer <= 0) {
        final dxHit = playerPos.x - position.x;
        final dyHit = playerPos.y - position.y;
        const strikeRange = GameConfig.zombieAttackRange + 4.0;
        if (dxHit * dxHit + dyHit * dyHit <= strikeRange * strikeRange &&
            _stunTimer <= 0) {
          _vfx?.spawn(
            'combat/zombie_attack',
            position: Vector2(
              (position.x + playerPos.x) * 0.5,
              (position.y + playerPos.y) * 0.5 - 4,
            ),
            displaySize: 24,
            priority: VfxPriority.enemyCombat,
          );
          onAttackPlayer(_pendingAttackDamage);
        }
      }
    }
    if (_slowTimer > 0) _slowTimer -= dt;
    if (_stunTimer > 0) _stunTimer -= dt;
    if (_burnTimer > 0) {
      _burnTimer -= dt;
      health -= _burnDps * dt;
      if (health <= 0) {
        _isDying = true;
        _dyingTimer = 1.0;
        _setAnim(ZombieAnimState.death);
        return;
      }
    }
    if (_hitFlashTimer > 0) {
      _hitFlashTimer -= dt;
      if (_hitFlashTimer <= 0) paint = _normalPaint;
    } else if (paint != _normalPaint) {
      paint = _normalPaint;
    }

    final targetPos = flareLurePos ?? playerPos;
    if (isFlying || flareLurePos != null) {
      _flowDir
        ..setFrom(targetPos)
        ..sub(position);
      if (_flowDir.length2 > 0) _flowDir.normalize();
    } else {
      flowField.sampleDirection(position, _flowDir);
      if (_flowDir.length2 == 0) {
        _flowDir
          ..setFrom(targetPos)
          ..sub(position);
        if (_flowDir.length2 > 0) _flowDir.normalize();
      }
    }

    _sepForce.setZero();
    const sepR = GameConfig.zombieSeparationRadius;
    const sepR2 = sepR * sepR;
    for (int i = 0; i < allZombies.length; i++) {
      final other = allZombies[i];
      if (!other.isAlive || identical(other, this)) continue;
      final dx = position.x - other.position.x;
      final dy = position.y - other.position.y;
      final d2 = dx * dx + dy * dy;
      if (d2 > 0.001 && d2 < sepR2) {
        final inv = 1.0 / d2;
        _sepForce.x += dx * inv;
        _sepForce.y += dy * inv;
      }
    }

    final dxP = playerPos.x - position.x;
    final dyP = playerPos.y - position.y;
    final dist2P = dxP * dxP + dyP * dyP;

    final bool spitterInRange = type == ZombieType.spitter && dist2P <= 125.0 * 125.0;
    final double slowMult = _stunTimer > 0 ? 0.0 : (_slowTimer > 0 ? 0.55 : 1.0);
    final double moveScale = (spitterInRange ? 0.15 : 1.0) * slowMult;

    final vx = (_flowDir.x * speed * moveScale) +
        _sepForce.x * GameConfig.zombieSeparationForce;
    final vy = (_flowDir.y * speed * moveScale) +
        _sepForce.y * GameConfig.zombieSeparationForce;

    final nextX = position.x + vx * dt;
    if (isFlying || !flowField.isBlockedWorld(nextX, position.y)) {
      position.x = nextX;
    }
    final nextY = position.y + vy * dt;
    if (isFlying || !flowField.isBlockedWorld(position.x, nextY)) {
      position.y = nextY;
    }

    final half = size.x * 0.4;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);

    priority = isFlying ? position.y.toInt() + 1000 : position.y.toInt();

    if (spitterInRange && _attackCooldown <= 0) {
      _attackCooldown = 2.1;
      _attackAnimTimer = 0.45;
      onSpit?.call(position, playerPos, attackDamage);
    } else if (dist2P <=
            GameConfig.zombieAttackRange * GameConfig.zombieAttackRange &&
        _attackCooldown <= 0) {
      _attackCooldown = GameConfig.zombieAttackCooldown;
      _attackAnimTimer = 0.55;
      _pendingAttackTimer = 0.24;
      _pendingAttackDamage = attackDamage;
    }

    if (_flowDir.x < -0.01) {
      _facingLeft = true;
    } else if (_flowDir.x > 0.01) {
      _facingLeft = false;
    }
    final desiredScaleX = _facingLeft ? -1.0 : 1.0;
    if (scale.x != desiredScaleX) {
      scale.x = desiredScaleX;
    }

    final ZombieAnimState nextState;
    if (_attackAnimTimer > 0) {
      nextState = ZombieAnimState.attack;
    } else if (_hurtAnimTimer > 0) {
      nextState = ZombieAnimState.hit;
    } else {
      nextState = ZombieAnimState.walk;
    }
    _setAnim(nextState);
  }

  void _setAnim(ZombieAnimState nextState) {
    final bank = _animBank;
    if (bank == null) return;
    if (nextState != _state) {
      _state = nextState;
      animation = bank[nextState];
      if (nextState == ZombieAnimState.attack ||
          nextState == ZombieAnimState.hit ||
          nextState == ZombieAnimState.death) {
        animationTicker?.reset();
      }
    }
  }

  static final Paint _shieldBadgePaint = Paint()..color = const Color(0xCC4DD0E1);

  @override
  void render(Canvas canvas) {
    if (!active) return;
    if (!_isDying) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.x * 0.5, size.y * 0.84),
          width: size.x * 0.54,
          height: size.y * 0.18,
        ),
        _shadowPaint,
      );
    }
    super.render(canvas);
    if (hasShield && !_isDying) {
      canvas.drawCircle(
        Offset(size.x * 0.5, size.y * 0.12),
        2.5,
        _shieldBadgePaint,
      );
    }
  }
}
