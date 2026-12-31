import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../effects/slice_arc.dart';

/// Special Katana melee weapon: 1.5s cooldown, spawns a crescent SliceArc.
class Katana extends Component {
  Katana({required this.slicePool});

  final SliceArcPool slicePool;

  static const double swingDuration = 0.22;

  double sliceDistanceTiles = GameConfig.katanaSliceDistanceTiles;
  double damage = GameConfig.katanaSliceDamage;

  double _cooldownTimer = 0;
  double _swingTimer = 0;
  final Vector2 _swingDir = Vector2(1, 0);

  bool get isReady => _cooldownTimer <= 0;
  bool get isSwinging => _swingTimer > 0;

  /// 0.0 when ready, 1.0 immediately after swing.
  double get cooldownProgress =>
      (_cooldownTimer / GameConfig.katanaCooldown).clamp(0.0, 1.0);

  bool swing(Vector2 origin, Vector2 facing) {
    if (!isReady || isSwinging) return false;

    _cooldownTimer = GameConfig.katanaCooldown;
    _swingTimer = swingDuration;
    _swingDir.setFrom(facing);
    if (_swingDir.length2 == 0) {
      _swingDir.setValues(1, 0);
    } else {
      _swingDir.normalize();
    }

    final spawnPos = origin + _swingDir * 14;
    slicePool.spawn(
      origin: spawnPos,
      direction: _swingDir,
      distance: sliceDistanceTiles * GameConfig.tileSize,
      damage: damage,
    );
    return true;
  }

  void updateWeapon(double dt) {
    if (_cooldownTimer > 0) {
      _cooldownTimer = (_cooldownTimer - dt).clamp(0.0, GameConfig.katanaCooldown);
    }
    if (_swingTimer > 0) {
      _swingTimer = (_swingTimer - dt).clamp(0.0, swingDuration);
    }
  }

  static final Paint _slashPaint = Paint()
    ..color = const Color(0xFFE0F7FA)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..strokeCap = StrokeCap.round;

  void renderSwingFx(Canvas canvas, Vector2 playerPos) {
    if (!isSwinging) return;
    final baseAngle = math.atan2(_swingDir.y, _swingDir.x);
    final t = 1.0 - (_swingTimer / swingDuration);
    final startAngle = baseAngle - 0.9 + t * 0.4;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(playerPos.x, playerPos.y),
        width: 34,
        height: 34,
      ),
      startAngle,
      1.3,
      false,
      _slashPaint,
    );
  }
}
