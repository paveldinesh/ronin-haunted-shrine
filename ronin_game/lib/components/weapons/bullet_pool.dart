import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// A single pooled bullet. Reused across shots to avoid per-frame allocations.
class Bullet extends PositionComponent {
  Bullet() : super(size: Vector2(6, 2), anchor: Anchor.center);

  bool active = false;
  final Vector2 velocity = Vector2.zero();
  double distanceTraveled = 0;
  double maxRange = GameConfig.m4BulletRange;
  double damage = GameConfig.m4Damage;

  static final Paint _corePaint = Paint()..color = const Color(0xFFFFE082);
  static final Paint _trailPaint = Paint()..color = const Color(0x88FF8F00);

  void spawn({
    required Vector2 origin,
    required Vector2 direction,
    required double speed,
    required double range,
    required double dmg,
  }) {
    position.setFrom(origin);
    velocity
      ..setFrom(direction)
      ..normalize()
      ..scale(speed);
    angle = velocity.screenAngle() - 1.5707963267948966;
    distanceTraveled = 0;
    maxRange = range;
    damage = dmg;
    active = true;
    priority = position.y.toInt() + 1;
  }

  void deactivate() {
    active = false;
  }

  void step(double dt) {
    if (!active) return;

    final stepX = velocity.x * dt;
    final stepY = velocity.y * dt;
    position.x += stepX;
    position.y += stepY;
    distanceTraveled += velocity.length * dt;
    priority = position.y.toInt() + 1;

    if (distanceTraveled >= maxRange ||
        position.x < 0 ||
        position.y < 0 ||
        position.x > GameConfig.worldWidth ||
        position.y > GameConfig.worldHeight) {
      deactivate();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    canvas.drawRect(const Rect.fromLTWH(-2, -1, 5, 2), _trailPaint);
    canvas.drawRect(const Rect.fromLTWH(0, -1, 4, 2), _corePaint);
  }
}

/// Pre-allocated pool of bullets for zero-allocation firing in hot loops.
class BulletPool extends Component {
  BulletPool({this.poolSize = 96});

  final int poolSize;
  late final List<Bullet> _bullets;
  int _nextIndex = 0;

  List<Bullet> get bullets => _bullets;

  void stepBullets(double worldDt) {
    for (int i = 0; i < _bullets.length; i++) {
      _bullets[i].step(worldDt);
    }
  }

  @override
  Future<void> onLoad() async {
    _bullets = List<Bullet>.generate(poolSize, (_) => Bullet(), growable: false);
    for (final b in _bullets) {
      await add(b);
    }
  }

  void spawn({
    required Vector2 origin,
    required Vector2 direction,
    double speed = GameConfig.m4BulletSpeed,
    double range = GameConfig.m4BulletRange,
    double damage = GameConfig.m4Damage,
  }) {
    for (int i = 0; i < _bullets.length; i++) {
      final idx = (_nextIndex + i) % _bullets.length;
      if (!_bullets[idx].active) {
        _bullets[idx].spawn(
          origin: origin,
          direction: direction,
          speed: speed,
          range: range,
          dmg: damage,
        );
        _nextIndex = (idx + 1) % _bullets.length;
        return;
      }
    }
  }
}
