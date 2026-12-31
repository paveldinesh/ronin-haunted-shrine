import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// A crescent-shaped katana slice arc that travels a fixed distance
/// and damages enemies along a narrow line. Pooled to avoid allocations.
class SliceArc extends PositionComponent {
  SliceArc() : super(size: Vector2(20, 28), anchor: Anchor.center);

  bool active = false;
  final Vector2 velocity = Vector2.zero();
  double distanceTraveled = 0;
  double maxDistance = GameConfig.katanaSliceDistanceTiles * GameConfig.tileSize;
  double damage = GameConfig.katanaSliceDamage;
  double halfWidth = GameConfig.katanaSliceWidth * 0.5;
  final Set<int> hitIds = <int>{};

  static final Paint _outerArcPaint = Paint()
    ..color = const Color(0xFF80CBC4)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5
    ..strokeCap = StrokeCap.round;

  static final Paint _innerArcPaint = Paint()
    ..color = const Color(0xFFE0F7FA)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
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
    priority = position.y.toInt() + 2;

    if (distanceTraveled >= maxDistance) {
      deactivate();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final fade = (1.0 - (distanceTraveled / maxDistance) * 0.45).clamp(0.0, 1.0);
    _outerArcPaint.color = Color.fromRGBO(128, 203, 196, fade);
    _innerArcPaint.color = Color.fromRGBO(224, 247, 250, fade);

    const rect = Rect.fromLTWH(-12, -13, 18, 26);
    canvas.drawArc(rect, -math.pi * 0.42, math.pi * 0.84, false, _outerArcPaint);
    canvas.drawArc(
      const Rect.fromLTWH(-10, -11, 16, 22),
      -math.pi * 0.36,
      math.pi * 0.72,
      false,
      _innerArcPaint,
    );
  }
}

/// Pre-allocated pool of katana slice arcs.
class SliceArcPool extends Component {
  SliceArcPool({this.poolSize = 8});

  final int poolSize;
  late final List<SliceArc> _arcs;
  int _nextIndex = 0;

  List<SliceArc> get arcs => _arcs;

  void stepArcs(double worldDt) {
    for (int i = 0; i < _arcs.length; i++) {
      _arcs[i].step(worldDt);
    }
  }

  @override
  Future<void> onLoad() async {
    _arcs = List<SliceArc>.generate(poolSize, (_) => SliceArc(), growable: false);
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
}
