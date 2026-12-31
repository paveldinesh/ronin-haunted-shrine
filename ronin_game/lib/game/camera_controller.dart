import 'dart:math' as math;

import 'package:flame/components.dart';
import '../config/game_config.dart';

/// Pure camera controller supporting 'follow' (with configurable dead zone,
/// exponential smoothing, edge clamping, smaller-world centering, and separate
/// visual shake offset) and 'sections' (tile-aligned ease-in-out slides).
class CameraController {
  CameraController({
    this.mode = GameConfig.cameraMode,
    this.worldWidth = GameConfig.worldWidth,
    this.worldHeight = GameConfig.worldHeight,
    this.viewportWidth = GameConfig.viewportWidth,
    this.viewportHeight = GameConfig.viewportHeight,
    this.followLerp = GameConfig.cameraFollowLerp,
    this.deadZoneWidth = GameConfig.cameraDeadZoneWidth,
    this.deadZoneHeight = GameConfig.cameraDeadZoneHeight,
    this.sectionSlideSeconds = GameConfig.cameraSectionSlideSeconds,
    this.tileSize = GameConfig.tileSize,
  });

  String mode;
  double worldWidth;
  double worldHeight;
  double viewportWidth;
  double viewportHeight;
  double followLerp;
  double deadZoneWidth;
  double deadZoneHeight;
  double sectionSlideSeconds;
  double tileSize;

  /// Unshaken logical camera center in world coordinates.
  final Vector2 logicalPos = Vector2.zero();

  /// Internal follow target (updated only when target leaves the dead zone).
  final Vector2 _followTarget = Vector2.zero();

  /// Rendered camera center = logicalPos + clamped shakeOffset.
  final Vector2 renderedPos = Vector2.zero();

  // Section mode state
  int _sectionX = 0;
  int _sectionY = 0;
  bool _isSliding = false;
  double _slideElapsed = 0.0;
  final Vector2 _slideStart = Vector2.zero();
  final Vector2 _slideEnd = Vector2.zero();

  double get sectionStepX =>
      math.max(tileSize, (viewportWidth / tileSize).floor() * tileSize);
  double get sectionStepY =>
      math.max(tileSize, (viewportHeight / tileSize).floor() * tileSize);

  int get sectionX => _sectionX;
  int get sectionY => _sectionY;
  bool get isSliding => _isSliding;

  /// Clamps a single axis to [halfVp, worldSize - halfVp], or centers at
  /// worldSize * 0.5 if the viewport is >= worldSize on that axis.
  double clampAxis(double pos, double vpSize, double worldSize) {
    final half = vpSize * 0.5;
    if (half >= worldSize * 0.5) {
      return worldSize * 0.5;
    }
    return pos.clamp(half, worldSize - half);
  }

  void clampVector(Vector2 v) {
    v.x = clampAxis(v.x, viewportWidth, worldWidth);
    v.y = clampAxis(v.y, viewportHeight, worldHeight);
  }

  /// Immediately centers the camera on [target] (used on spawn, teleport, resize).
  void snapToTarget(Vector2 target, {Vector2? shakeOffset}) {
    if (mode == 'sections') {
      _sectionX = (target.x / sectionStepX).floor().clamp(0, 999);
      _sectionY = (target.y / sectionStepY).floor().clamp(0, 999);
      _isSliding = false;
      _slideElapsed = 0.0;
      logicalPos.setFrom(_sectionCenter(_sectionX, _sectionY));
    } else {
      _followTarget.setFrom(target);
      clampVector(_followTarget);
      logicalPos.setFrom(_followTarget);
    }
    _applyShake(shakeOffset);
  }

  void update(
    double dt,
    Vector2 target, {
    Vector2? shakeOffset,
  }) {
    if (mode == 'sections') {
      _updateSections(dt, target);
    } else {
      _updateFollow(dt, target);
    }
    _applyShake(shakeOffset);
  }

  void _updateFollow(double dt, Vector2 target) {
    final halfDzW = deadZoneWidth * 0.5;
    final halfDzH = deadZoneHeight * 0.5;

    final dx = target.x - _followTarget.x;
    final dy = target.y - _followTarget.y;

    if (dx > halfDzW) {
      _followTarget.x = target.x - halfDzW;
    } else if (dx < -halfDzW) {
      _followTarget.x = target.x + halfDzW;
    }

    if (dy > halfDzH) {
      _followTarget.y = target.y - halfDzH;
    } else if (dy < -halfDzH) {
      _followTarget.y = target.y + halfDzH;
    }

    clampVector(_followTarget);

    // Frame-rate independent exponential smoothing
    final alpha = 1.0 - math.exp(-followLerp * dt);
    logicalPos.x += (_followTarget.x - logicalPos.x) * alpha;
    logicalPos.y += (_followTarget.y - logicalPos.y) * alpha;

    if ((_followTarget.x - logicalPos.x).abs() < 0.02) {
      logicalPos.x = _followTarget.x;
    }
    if ((_followTarget.y - logicalPos.y).abs() < 0.02) {
      logicalPos.y = _followTarget.y;
    }
    clampVector(logicalPos);
  }

  void _updateSections(double dt, Vector2 target) {
    final stepX = sectionStepX;
    final stepY = sectionStepY;
    const double hysteresis = 4.0;

    int nextSecX = _sectionX;
    int nextSecY = _sectionY;

    final leftEdge = _sectionX * stepX;
    final rightEdge = (_sectionX + 1) * stepX;
    if (target.x < leftEdge - hysteresis) {
      nextSecX = (target.x / stepX).floor();
    } else if (target.x > rightEdge + hysteresis) {
      nextSecX = (target.x / stepX).floor();
    }

    final topEdge = _sectionY * stepY;
    final bottomEdge = (_sectionY + 1) * stepY;
    if (target.y < topEdge - hysteresis) {
      nextSecY = (target.y / stepY).floor();
    } else if (target.y > bottomEdge + hysteresis) {
      nextSecY = (target.y / stepY).floor();
    }

    final maxSecX = math.max(0, ((worldWidth - 1) / stepX).floor());
    final maxSecY = math.max(0, ((worldHeight - 1) / stepY).floor());
    nextSecX = nextSecX.clamp(0, maxSecX);
    nextSecY = nextSecY.clamp(0, maxSecY);

    if (nextSecX != _sectionX || nextSecY != _sectionY) {
      _sectionX = nextSecX;
      _sectionY = nextSecY;
      _slideStart.setFrom(logicalPos);
      _slideEnd.setFrom(_sectionCenter(_sectionX, _sectionY));
      _slideElapsed = 0.0;
      _isSliding = true;
    }

    if (_isSliding) {
      _slideElapsed += dt;
      final t = (sectionSlideSeconds <= 0)
          ? 1.0
          : (_slideElapsed / sectionSlideSeconds).clamp(0.0, 1.0);
      // Smoothstep ease-in-out
      final eased = t * t * (3.0 - 2.0 * t);
      logicalPos.x = _slideStart.x + (_slideEnd.x - _slideStart.x) * eased;
      logicalPos.y = _slideStart.y + (_slideEnd.y - _slideStart.y) * eased;
      clampVector(logicalPos);
      if (t >= 1.0) {
        _isSliding = false;
        logicalPos.setFrom(_slideEnd);
      }
    }
  }

  Vector2 _sectionCenter(int secX, int secY) {
    final center = Vector2(
      secX * sectionStepX + sectionStepX * 0.5,
      secY * sectionStepY + sectionStepY * 0.5,
    );
    clampVector(center);
    return center;
  }

  void _applyShake(Vector2? shakeOffset) {
    renderedPos.setFrom(logicalPos);
    if (shakeOffset != null && shakeOffset.length2 > 0) {
      final maxShake = GameConfig.screenShakeMaxWorldUnits;
      final len = shakeOffset.length;
      if (len > maxShake) {
        renderedPos.x += shakeOffset.x * (maxShake / len);
        renderedPos.y += shakeOffset.y * (maxShake / len);
      } else {
        renderedPos.add(shakeOffset);
      }
    }
  }
}
