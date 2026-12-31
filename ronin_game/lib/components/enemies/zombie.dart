import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../world/flow_field.dart';
import '../sprites/directional_sheet.dart';

enum ZombieAnimState { idle, walk, attack, hit, death }

/// Pooled Zombie Samurai enemy with full 8-direction animation states.
class Zombie extends SpriteAnimationComponent with HasGameReference {
  Zombie({required this.id})
      : super(
          size: Vector2.all(GameConfig.zombieSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final int id;
  bool active = false;
  bool _isDying = false;
  double _dyingTimer = 0;
  double health = GameConfig.zombieBaseHealth;
  double maxHealth = GameConfig.zombieBaseHealth;
  double speed = GameConfig.zombieBaseSpeed;
  double _attackCooldown = 0;
  double _attackAnimTimer = 0;
  double _hitFlashTimer = 0;

  final Vector2 _flowDir = Vector2.zero();
  final Vector2 _sepForce = Vector2.zero();

  Map<ZombieAnimState, List<SpriteAnimation>>? _animBank;
  ZombieAnimState _state = ZombieAnimState.walk;
  int _dirRow = 0;

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xAAFFFFFF), BlendMode.srcATop);

  bool get isAlive => active && !_isDying;

  @override
  Future<void> onLoad() async {
    _animBank = {
      ZombieAnimState.idle: await DirectionalSheet.load8Dir(
        game,
        'sprites/zombie/idle.png',
        columns: 4,
        frameSize: 64,
        stepTime: 0.20,
      ),
      ZombieAnimState.walk: await DirectionalSheet.load8Dir(
        game,
        'sprites/zombie/walk.png',
        columns: 6,
        frameSize: 64,
        stepTime: 0.12,
      ),
      ZombieAnimState.attack: await DirectionalSheet.load8Dir(
        game,
        'sprites/zombie/attack.png',
        columns: 6,
        frameSize: 64,
        stepTime: 0.11,
        loop: false,
      ),
      ZombieAnimState.hit: await DirectionalSheet.load8Dir(
        game,
        'sprites/zombie/hit.png',
        columns: 3,
        frameSize: 64,
        stepTime: 0.08,
        loop: false,
      ),
      ZombieAnimState.death: await DirectionalSheet.load8Dir(
        game,
        'sprites/zombie/death.png',
        columns: 8,
        frameSize: 64,
        stepTime: 0.085,
        loop: false,
      ),
    };
    animation = _animBank![ZombieAnimState.walk]![0];
    paint = _normalPaint;
  }

  void spawn({
    required Vector2 spawnPos,
    required double difficulty,
  }) {
    position.setFrom(spawnPos);
    maxHealth = GameConfig.zombieBaseHealth * difficulty;
    health = maxHealth;
    speed = GameConfig.zombieBaseSpeed * (1.0 + (difficulty - 1.0) * 0.25);
    _attackCooldown = 0;
    _attackAnimTimer = 0;
    _hitFlashTimer = 0;
    _isDying = false;
    _dyingTimer = 0;
    active = true;
    priority = position.y.toInt();
    // Randomize animation starting frame so hordes don't step in lockstep
    animationTicker?.update((id * 0.13 + math.Random().nextDouble() * 0.4));
  }

  void deactivate() {
    active = false;
    _isDying = false;
  }

  /// Returns true if this hit killed the zombie.
  bool takeDamage(double dmg) {
    if (!isAlive) return false;
    health -= dmg;
    _hitFlashTimer = 0.10;
    if (health <= 0) {
      _isDying = true;
      _dyingTimer = 0.65;
      _setAnim(ZombieAnimState.death, _dirRow);
      return true;
    }
    return false;
  }

  void stepZombie(
    double dt, {
    required Vector2 playerPos,
    required FlowField flowField,
    required List<Zombie> allZombies,
    required void Function(double dmg) onAttackPlayer,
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
    if (_hitFlashTimer > 0) {
      _hitFlashTimer -= dt;
      paint = _hitFlashTimer > 0 ? _flashPaint : _normalPaint;
    } else if (paint != _normalPaint) {
      paint = _normalPaint;
    }

    flowField.sampleDirection(position, _flowDir);
    if (_flowDir.length2 == 0) {
      _flowDir
        ..setFrom(playerPos)
        ..sub(position);
      if (_flowDir.length2 > 0) _flowDir.normalize();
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

    final vx = _flowDir.x * speed + _sepForce.x * GameConfig.zombieSeparationForce;
    final vy = _flowDir.y * speed + _sepForce.y * GameConfig.zombieSeparationForce;

    final nextX = position.x + vx * dt;
    if (!flowField.isBlockedWorld(nextX, position.y)) {
      position.x = nextX;
    }
    final nextY = position.y + vy * dt;
    if (!flowField.isBlockedWorld(position.x, nextY)) {
      position.y = nextY;
    }

    final half = GameConfig.zombieSize * 0.4;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);

    priority = position.y.toInt();

    final dxP = playerPos.x - position.x;
    final dyP = playerPos.y - position.y;
    if (dxP * dxP + dyP * dyP <=
            GameConfig.zombieAttackRange * GameConfig.zombieAttackRange &&
        _attackCooldown <= 0) {
      _attackCooldown = GameConfig.zombieAttackCooldown;
      _attackAnimTimer = 0.45;
      onAttackPlayer(GameConfig.zombieBaseDamage);
    }

    final row = _flowDir.length2 > 0
        ? DirectionalSheet.directionRow(_flowDir)
        : _dirRow;
    final nextState = _hitFlashTimer > 0
        ? ZombieAnimState.hit
        : (_attackAnimTimer > 0 ? ZombieAnimState.attack : ZombieAnimState.walk);
    _setAnim(nextState, row);
  }

  void _setAnim(ZombieAnimState nextState, int row) {
    final bank = _animBank;
    if (bank == null) return;
    if (nextState != _state || row != _dirRow) {
      _state = nextState;
      _dirRow = row;
      animation = bank[nextState]![row];
      if (nextState == ZombieAnimState.attack ||
          nextState == ZombieAnimState.hit ||
          nextState == ZombieAnimState.death) {
        animationTicker?.reset();
      }
    }
  }

  static final Paint _shadowPaint = Paint()..color = const Color(0x66040D10);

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
  }
}
