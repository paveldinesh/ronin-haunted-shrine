import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

class RedFlare {
  bool active = false;
  final Vector2 position = Vector2.zero();
  double remaining = 0.0;
  static const double maxDuration = 20.0;
  static const double lureRadius = 180.0;
  static const double lightRadius = 90.0;

  double get intensity => (remaining / maxDuration).clamp(0.0, 1.0);
}

/// Pooled red flare system: lights a radius, draws nearby zombies,
/// and burns out slowly over ~20 seconds.
class RedFlarePool extends Component {
  RedFlarePool({this.poolSize = 4})
      : flares = List<RedFlare>.generate(poolSize, (_) => RedFlare(), growable: false),
        super(priority: 650000);

  final int poolSize;
  final List<RedFlare> flares;
  double _animTime = 0.0;

  static final Paint _stickPaint = Paint()..color = const Color(0xFFFF1744);

  void dropFlare(Vector2 pos) {
    for (int i = 0; i < flares.length; i++) {
      final f = flares[i];
      if (!f.active) {
        f.active = true;
        f.position.setFrom(pos);
        f.remaining = RedFlare.maxDuration;
        return;
      }
    }
    // Reuse oldest slot if pool is full
    flares[0].active = true;
    flares[0].position.setFrom(pos);
    flares[0].remaining = RedFlare.maxDuration;
  }

  void stepFlares(double worldDt) {
    _animTime += worldDt;
    for (int i = 0; i < flares.length; i++) {
      final f = flares[i];
      if (!f.active) continue;
      f.remaining -= worldDt;
      if (f.remaining <= 0) {
        f.active = false;
        f.remaining = 0.0;
      }
    }
  }

  /// Returns the nearest active flare within [RedFlare.lureRadius] of [pos], or null.
  Vector2? nearestLureFor(Vector2 pos) {
    const double r2 = RedFlare.lureRadius * RedFlare.lureRadius;
    double bestD2 = r2;
    Vector2? best;
    for (int i = 0; i < flares.length; i++) {
      final f = flares[i];
      if (!f.active) continue;
      final dx = f.position.x - pos.x;
      final dy = f.position.y - pos.y;
      final d2 = dx * dx + dy * dy;
      if (d2 <= bestD2) {
        bestD2 = d2;
        best = f.position;
      }
    }
    return best;
  }

  void clearAll() {
    for (final f in flares) {
      f.active = false;
      f.remaining = 0.0;
    }
  }

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < flares.length; i++) {
      final f = flares[i];
      if (!f.active) continue;
      final inten = f.intensity;
      final pulse = 1.0 + 0.08 * math.sin(_animTime * 10.0 + i);
      final glowR = RedFlare.lightRadius * (0.35 + 0.65 * inten) * pulse;
      final glowPaint = Paint()
        ..color = Color.fromRGBO(255, 45, 65, 0.28 * inten)
        ..blendMode = BlendMode.plus;
      canvas.drawCircle(Offset(f.position.x, f.position.y), glowR, glowPaint);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(f.position.x, f.position.y),
          width: 4,
          height: 2,
        ),
        _stickPaint,
      );
    }
  }
}
