import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// Zero-allocation pooled rain particle system.
/// Starts gently and ramps up over [GameConfig.rainRampDuration].
/// Can be toggled off in settings for performance.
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
  double elapsed = 0;
  Vector2 cameraTopLeft = Vector2.zero();

  static final Paint _rainPaint = Paint()
    ..color = const Color(0x66B2DFDB)
    ..strokeWidth = 1.0;

  @override
  Future<void> onLoad() async {
    for (int i = 0; i < maxParticles; i++) {
      _x[i] = _rng.nextDouble() * GameConfig.viewportWidth;
      _y[i] = _rng.nextDouble() * GameConfig.viewportHeight;
      _speed[i] = 170.0 + _rng.nextDouble() * 80.0;
      _len[i] = 5.0 + _rng.nextDouble() * 5.0;
    }
  }

  /// Active particle count ramps from 20% to 100% over [GameConfig.rainRampDuration].
  int get activeCount {
    if (!enabled) return 0;
    final t = (elapsed / GameConfig.rainRampDuration).clamp(0.0, 1.0);
    return (maxParticles * (0.20 + 0.80 * t)).round();
  }

  void stepRain(double dt, Vector2 camCenter) {
    if (!enabled) return;
    elapsed += dt;
    cameraTopLeft.setValues(
      camCenter.x - GameConfig.viewportWidth * 0.5,
      camCenter.y - GameConfig.viewportHeight * 0.5,
    );

    final count = activeCount;
    const w = GameConfig.viewportWidth;
    const h = GameConfig.viewportHeight;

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
