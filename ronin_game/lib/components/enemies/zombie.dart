import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../world/flow_field.dart';
import '../sprites/directional_sheet.dart';

/// Pooled Zombie Samurai enemy with 8-direction walk animations.
class Zombie extends SpriteAnimationComponent with HasGameReference {
  Zombie({required this.id})
      : super(
          size: Vector2.all(GameConfig.zombieSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final int id;
  bool active = false;
  double health = GameConfig.zombieBaseHealth;
  double maxHealth = GameConfig.zombieBaseHealth;
  double speed = GameConfig.zombieBaseSpeed;
  double _attackCooldown = 0;
  double _hitFlashTimer = 0;

  final Vector2 _flowDir = Vector2.zero();
  final Vector2 _sepForce = Vector2.zero();

  List<SpriteAnimation>? _walkAnims;
  int _dirRow = 0;

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xAAFFFFFF), BlendMode.srcATop);

  @override
  Future<void> onLoad() async {
    _walkAnims = await DirectionalSheet.load8Dir(
      game,
      'sprites/zombie/walk.png',
      columns: 6,
      frameSize: 64,
      stepTime: 0.12,
    );
    animation = _walkAnims![0];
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
    _hitFlashTimer = 0;
    active = true;
    priority = position.y.toInt();
  }

  void deactivate() {
    active = false;
  }

  bool takeDamage(double dmg) {
    if (!active) return false;
    health -= dmg;
    _hitFlashTimer = 0.08;
    if (health <= 0) {
      deactivate();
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

    if (_attackCooldown > 0) _attackCooldown -= dt;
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
      if (!other.active || identical(other, this)) continue;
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

    if (_walkAnims != null && _flowDir.length2 > 0) {
      final row = DirectionalSheet.directionRow(_flowDir);
      if (row != _dirRow) {
        _dirRow = row;
        animation = _walkAnims![row];
      }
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
      onAttackPlayer(GameConfig.zombieBaseDamage);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    super.render(canvas);
  }
}
