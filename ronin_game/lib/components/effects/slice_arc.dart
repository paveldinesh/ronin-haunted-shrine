import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import 'vfx_system.dart';

/// A crescent-shaped katana slice arc that travels a fixed distance
/// and damages enemies along a narrow line. Pooled to avoid allocations.
class SliceArc extends PositionComponent {
  SliceArc({required this.pool}) : super(size: Vector2(36, 36), anchor: Anchor.center);

  final SliceArcPool pool;
  bool active = false;
  final Vector2 velocity = Vector2.zero();
  double distanceTraveled = 0;
  double maxDistance = GameConfig.katanaSliceDistanceTiles * GameConfig.tileSize;
  double damage = GameConfig.katanaSliceDamage;
  double halfWidth = GameConfig.katanaSliceWidth * 0.5;
  double _animTime = 0;
  final Set<int> hitIds = <int>{};

  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.none
    ..blendMode = BlendMode.plus;
  static final Paint _outerArcPaint = Paint()
    ..color = const Color(0xFF80CBC4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round;

  void spawn({
    required Vector2 origin,
    required Vector2 direction,
    required double distance,
    required double dmg,
  }) {
    position.setFrom(origin);
    velocity
      ..setFrom(direction)
      ..normalize()
      ..scale(GameConfig.katanaSliceSpeed);
    angle = math.atan2(velocity.y, velocity.x);
    distanceTraveled = 0;
    maxDistance = distance;
    damage = dmg;
    _animTime = 0;
    hitIds.clear();
    active = true;
    priority = position.y.toInt() + 2;
  }

  void deactivate() {
    active = false;
  }

  void step(double dt) {
    if (!active) return;

    position.x += velocity.x * dt;
    position.y += velocity.y * dt;
    distanceTraveled += velocity.length * dt;
    _animTime += dt;
    priority = position.y.toInt() + 2;

    if (distanceTraveled >= maxDistance) {
      pool.vfx?.spawn(
        'katana/slice_end',
        position: position,
        displaySize: 32,
        angle: angle,
        priority: VfxPriority.playerCombat,
      );
      deactivate();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final frames = pool.frames;
    if (frames != null && frames.isNotEmpty) {
      final idx = (_animTime / 0.065).floor() % frames.length;
      frames[idx].render(
        canvas,
        position: Vector2.zero(),
        size: size,
        overridePaint: _spritePaint,
      );
      return;
    }

    final fade = (1.0 - (distanceTraveled / maxDistance) * 0.45).clamp(0.0, 1.0);
    _outerArcPaint.color = Color.fromRGBO(128, 203, 196, fade);
    canvas.drawArc(
      const Rect.fromLTWH(2, 2, 24, 30),
      -math.pi * 0.42,
      math.pi * 0.84,
      false,
      _outerArcPaint,
    );
  }
}

/// Pre-allocated pool of katana slice arcs.
class SliceArcPool extends Component {
  SliceArcPool({this.poolSize = 8, this.vfx});

  final int poolSize;
  final VfxSystem? vfx;
  late final List<SliceArc> _arcs;
  int _nextIndex = 0;
  List<Sprite>? frames;

  List<SliceArc> get arcs => _arcs;

  @override
  Future<void> onLoad() async {
    final g = findGame();
    if (g != null) {
      try {
        final img = await g.images.load('vfx/katana/traveling_crescent.png');
        frames = List<Sprite>.generate(
          8,
          (i) => Sprite(
            img,
            srcPosition: Vector2(i * 96.0, 0),
            srcSize: Vector2.all(96),
          ),
          growable: false,
        );
      } catch (_) {}
    }

    _arcs = List<SliceArc>.generate(
      poolSize,
      (_) => SliceArc(pool: this),
      growable: false,
    );
    for (final arc in _arcs) {
      await add(arc);
    }
  }

  void spawn({
    required Vector2 origin,
    required Vector2 direction,
    required double distance,
    required double damage,
  }) {
    for (int i = 0; i < _arcs.length; i++) {
      final idx = (_nextIndex + i) % _arcs.length;
      if (!_arcs[idx].active) {
        _arcs[idx].spawn(
          origin: origin,
          direction: direction,
          distance: distance,
          dmg: damage,
        );
        _nextIndex = (idx + 1) % _arcs.length;
        return;
      }
    }
  }

  void stepArcs(double worldDt) {
    for (int i = 0; i < _arcs.length; i++) {
      _arcs[i].step(worldDt);
    }
  }
}
