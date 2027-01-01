import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

class SpitProjectile {
  bool active = false;
  final Vector2 position = Vector2.zero();
  final Vector2 velocity = Vector2.zero();
  double life = 0;
  double damage = 10.0;
}

/// Zero-allocation pool for acid spit projectiles fired by Spitter zombies.
class SpitProjectilePool extends Component {
  SpitProjectilePool({this.poolSize = 24})
      : projectiles = List<SpitProjectile>.generate(
          poolSize,
          (_) => SpitProjectile(),
          growable: false,
        ),
        super(priority: 750000);

  final int poolSize;
  final List<SpitProjectile> projectiles;

  static final Paint _outerPaint = Paint()..color = const Color(0xCC76FF03);
  static final Paint _corePaint = Paint()..color = const Color(0xFFCCFF90);

  void spawn({
    required Vector2 origin,
    required Vector2 target,
    double speed = 135.0,
    double damage = 10.0,
  }) {
    for (int i = 0; i < projectiles.length; i++) {
      final p = projectiles[i];
      if (p.active) continue;
      p.active = true;
      p.position.setFrom(origin);
      p.velocity
        ..setFrom(target)
        ..sub(origin);
      if (p.velocity.length2 > 0) {
        p.velocity.normalize();
      } else {
        p.velocity.setValues(1, 0);
      }
      p.velocity.scale(speed);
      p.life = 1.8;
      p.damage = damage;
      return;
    }
  }

  void stepProjectiles(
    double worldDt, {
    required Vector2 playerPos,
    required bool Function(double x, double y) isBlocked,
    required void Function(double dmg) onHitPlayer,
  }) {
    const double hitR2 = 12.0 * 12.0;
    for (int i = 0; i < projectiles.length; i++) {
      final p = projectiles[i];
      if (!p.active) continue;

      p.life -= worldDt;
      if (p.life <= 0) {
        p.active = false;
        continue;
      }

      p.position.x += p.velocity.x * worldDt;
      p.position.y += p.velocity.y * worldDt;

      if (p.position.x < 0 ||
          p.position.y < 0 ||
          p.position.x > GameConfig.worldWidth ||
          p.position.y > GameConfig.worldHeight ||
          isBlocked(p.position.x, p.position.y)) {
        p.active = false;
        continue;
      }

      final dx = p.position.x - playerPos.x;
      final dy = p.position.y - playerPos.y;
      if (dx * dx + dy * dy <= hitR2) {
        p.active = false;
        onHitPlayer(p.damage);
      }
    }
  }

  void clearAll() {
    for (final p in projectiles) {
      p.active = false;
    }
  }

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < projectiles.length; i++) {
      final p = projectiles[i];
      if (!p.active) continue;
      final c = Offset(p.position.x, p.position.y - 6);
      canvas.drawCircle(c, 3.5, _outerPaint);
      canvas.drawCircle(c, 1.8, _corePaint);
    }
  }
}
