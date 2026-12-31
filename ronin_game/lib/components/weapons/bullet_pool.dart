import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// A single pooled bullet. Reused across shots to avoid per-frame allocations.
class Bullet extends PositionComponent {
  Bullet({required this.pool}) : super(size: Vector2(14, 14), anchor: Anchor.center);

  final BulletPool pool;
  bool active = false;
  final Vector2 velocity = Vector2.zero();
  double distanceTraveled = 0;
  double maxRange = GameConfig.m4BulletRange;
  double damage = GameConfig.m4Damage;

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _corePaint = Paint()..color = const Color(0xFFFFE082);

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
    angle = math.atan2(velocity.y, velocity.x);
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

    position.x += velocity.x * dt;
    position.y += velocity.y * dt;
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
    final tracer = pool.tracerSprite;
    if (tracer != null) {
      tracer.render(
        canvas,
        position: Vector2.zero(),
        size: size,
        overridePaint: _spritePaint,
      );
      return;
    }
    canvas.drawRect(const Rect.fromLTWH(4, 6, 5, 2), _corePaint);
  }
}

/// Pre-allocated pool of bullets for zero-allocation firing in hot loops.
class BulletPool extends Component {
  BulletPool({this.poolSize = 96});

  final int poolSize;
  late final List<Bullet> _bullets;
  int _nextIndex = 0;
  Sprite? tracerSprite;

  List<Bullet> get bullets => _bullets;

  void stepBullets(double worldDt) {
    for (int i = 0; i < _bullets.length; i++) {
      _bullets[i].step(worldDt);
    }
  }

  @override
  Future<void> onLoad() async {
    final g = findGame();
    if (g != null) {
      try {
        final img = await g.images.load('vfx/m4/bullet_tracer.png');
        tracerSprite = Sprite(
          img,
          srcPosition: Vector2.zero(),
          srcSize: Vector2.all(64),
        );
      } catch (_) {}
    }

    _bullets = List<Bullet>.generate(
      poolSize,
      (_) => Bullet(pool: this),
      growable: false,
    );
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
