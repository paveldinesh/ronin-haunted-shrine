import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// Zero-allocation pooled rain particle system.
/// Subtle, non-intrusive streaks that ramp gently and support full-screen width.
class RainSystem extends Component {
  RainSystem({this.maxParticles = GameConfig.maxRainParticles})
      : _x = Float32List(maxParticles),
        _y = Float32List(maxParticles),
        _speed = Float32List(maxParticles),
        _len = Float32List(maxParticles),
        super(priority: 950000);

  final int maxParticles;
  final Float32List _x;
  final Float32List _y;
  final Float32List _speed;
  final Float32List _len;
  final math.Random _rng = math.Random(42);

  bool enabled = true;
  int rank = 1;
  double elapsed = 0;
  double viewportWidth = GameConfig.viewportWidth;
  double viewportHeight = GameConfig.viewportHeight;
  final Vector2 cameraTopLeft = Vector2.zero();

  static final Paint _rainPaint = Paint()
    ..color = const Color(0x38B2DFDB)
    ..strokeWidth = 0.8;

  @override
  Future<void> onLoad() async {
    for (int i = 0; i < maxParticles; i++) {
      _x[i] = _rng.nextDouble() * viewportWidth;
      _y[i] = _rng.nextDouble() * viewportHeight;
      _speed[i] = 165.0 + _rng.nextDouble() * 70.0;
      _len[i] = 4.0 + _rng.nextDouble() * 4.0;
    }
  }

  /// Active particle count starts gently (20%) and gets heavier as [rank]
  /// rises toward [GameConfig.maxRank] (or over [GameConfig.rainRampDuration]).
  int get activeCount {
    if (!enabled) return 0;
    final rankT = ((rank - 1) / (GameConfig.maxRank - 1)).clamp(0.0, 1.0);
    final timeT = (elapsed / GameConfig.rainRampDuration).clamp(0.0, 1.0);
    final t = math.max(rankT, timeT);
    return (maxParticles * (0.20 + 0.80 * t)).round();
  }

  void stepRain(
    double dt,
    Vector2 camCenter, {
    double? vpWidth,
    double? vpHeight,
  }) {
    if (!enabled) return;
    if (vpWidth != null) viewportWidth = vpWidth;
    if (vpHeight != null) viewportHeight = vpHeight;

    elapsed += dt;
    cameraTopLeft.setValues(
      camCenter.x - viewportWidth * 0.5,
      camCenter.y - viewportHeight * 0.5,
    );

    final count = activeCount;
    final w = viewportWidth;
    final h = viewportHeight;

    for (int i = 0; i < count; i++) {
      _x[i] -= _speed[i] * 0.22 * dt;
      _y[i] += _speed[i] * dt;

      if (_y[i] > h) {
        _y[i] -= h;
        _x[i] = _rng.nextDouble() * w;
      }
      if (_x[i] < 0) {
        _x[i] += w;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!enabled) return;
    final count = activeCount;
    final ox = cameraTopLeft.x;
    final oy = cameraTopLeft.y;

    for (int i = 0; i < count; i++) {
      final x1 = ox + _x[i];
      final y1 = oy + _y[i];
      final len = _len[i];
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x1 - len * 0.22, y1 + len),
        _rainPaint,
      );
    }
  }
}
