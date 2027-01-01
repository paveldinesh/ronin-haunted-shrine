import 'dart:math' as math;

/// Coordinates rank-based lightning warnings/flashes (<= 3/sec) and
/// Blackout mode darkness + shrinking player light radius.
class WeatherController {
  WeatherController({math.Random? rng}) : _rng = rng ?? math.Random();

  final math.Random _rng;

  bool blackoutEnabled = false;
  double blackoutDepth = 0.0; // 0.0 .. 1.0
  double userBrightness = 1.0; // 0.5 .. 1.5

  // Lightning state
  double _nextStrikeTimer = 14.0;
  double _warningTimer = 0.0;
  double _flashTimer = 0.0;
  double _minFlashCooldown = 0.0; // enforces <= 3 flashes/sec (0.34s min gap)
  int _flashesInWindow = 0;
  double _windowTimer = 0.0;

  bool get isWarningActive => _warningTimer > 0;
  bool get isFlashActive => _flashTimer > 0;

  /// Player's personal light radius in world px; shrinks as blackout deepens.
  double get playerLightRadius => (124.0 - 72.0 * blackoutDepth).clamp(48.0, 124.0);

  /// Lantern brightness multiplier [0.22..1.0].
  double get lanternAmbientFactor => (1.0 - 0.78 * blackoutDepth).clamp(0.22, 1.0);

  /// Flash opacity (0..0.28) when [reduceFlashes] is false; 0 otherwise.
  double flashOpacity({required bool reduceFlashes}) {
    if (reduceFlashes || _flashTimer <= 0) return 0.0;
    return (_flashTimer / 0.14).clamp(0.0, 1.0) * 0.28;
  }

  /// Dim-and-tint opacity used instead of bright flash when [reduceFlashes] is true.
  double dimTintOpacity({required bool reduceFlashes}) {
    if (!reduceFlashes || _flashTimer <= 0) return 0.0;
    return (_flashTimer / 0.14).clamp(0.0, 1.0) * 0.22;
  }

  /// Brief subtle sky brighten during the ~1s pre-strike warning.
  double warningSkyBrighten({required bool reduceFlashes}) {
    if (reduceFlashes || _warningTimer <= 0) return 0.0;
    return 0.08;
  }

  /// Blackout darkness opacity adjusted by [userBrightness].
  double get blackoutOverlayOpacity {
    if (!blackoutEnabled && blackoutDepth <= 0.01) return 0.0;
    final raw = 0.68 * blackoutDepth;
    final adjusted = raw / userBrightness.clamp(0.5, 1.5);
    return adjusted.clamp(0.0, 0.88);
  }

  void step(
    double dt, {
    required int rank,
    required bool rainEnabled,
    void Function()? onWarningStart,
    void Function()? onStrike,
  }) {
    // Update blackout depth smoothly
    final targetDepth = blackoutEnabled
        ? (0.45 + 0.55 * ((rank - 1) / 17.0)).clamp(0.45, 1.0)
        : 0.0;
    if (blackoutDepth < targetDepth) {
      blackoutDepth = (blackoutDepth + dt * 0.25).clamp(0.0, targetDepth);
    } else if (blackoutDepth > targetDepth) {
      blackoutDepth = (blackoutDepth - dt * 0.5).clamp(targetDepth, 1.0);
    }

    // Flash rate window (<= 3 per second)
    _windowTimer += dt;
    if (_windowTimer >= 1.0) {
      _windowTimer = 0.0;
      _flashesInWindow = 0;
    }
    if (_minFlashCooldown > 0) {
      _minFlashCooldown = (_minFlashCooldown - dt).clamp(0.0, 1.0);
    }
    if (_flashTimer > 0) {
      _flashTimer = (_flashTimer - dt).clamp(0.0, 1.0);
    }

    if (!rainEnabled || rank < 4) {
      _warningTimer = 0.0;
      return;
    }

    if (_warningTimer > 0) {
      _warningTimer -= dt;
      if (_warningTimer <= 0) {
        _warningTimer = 0.0;
        triggerFlash();
        onStrike?.call();
      }
      return;
    }

    _nextStrikeTimer -= dt;
    if (_nextStrikeTimer <= 0) {
      final rankScale = (1.0 - (rank - 4) / 20.0).clamp(0.45, 1.0);
      _nextStrikeTimer = (12.0 + _rng.nextDouble() * 14.0) * rankScale;
      _warningTimer = 1.0; // ~1 second early warning
      onWarningStart?.call();
    }
  }

  /// Triggers a lightning flash if under the <= 3/sec cap.
  bool triggerFlash() {
    if (_minFlashCooldown > 0 || _flashesInWindow >= 3) return false;
    _minFlashCooldown = 0.34;
    _flashesInWindow++;
    _flashTimer = 0.14;
    return true;
  }

  void reset() {
    blackoutDepth = 0.0;
    _warningTimer = 0.0;
    _flashTimer = 0.0;
    _minFlashCooldown = 0.0;
    _flashesInWindow = 0;
    _windowTimer = 0.0;
    _nextStrikeTimer = 14.0;
  }
}
