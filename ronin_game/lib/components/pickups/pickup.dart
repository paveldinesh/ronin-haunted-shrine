import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

enum PickupType { ammo, xp, shrineBlade }

/// Pooled pickup item (ammo, XP orb, or Shrine Blade) with 2-tile magnet pull.
class Pickup extends PositionComponent {
  Pickup() : super(size: Vector2.all(10), anchor: Anchor.center);

  bool active = false;
  PickupType type = PickupType.ammo;
  double amount = 0;

  static final Paint _ammoPaint = Paint()..color = const Color(0xFFFFB300);
  static final Paint _ammoTrim = Paint()..color = const Color(0xFFFFE082);
  static final Paint _xpPaint = Paint()..color = const Color(0xFF4DD0E1);
  static final Paint _xpCore = Paint()..color = const Color(0xFFE0F7FA);
  static final Paint _bladePaint = Paint()..color = const Color(0xFFAB47BC);
  static final Paint _bladeCore = Paint()..color = const Color(0xFFF3E5F5);

  void spawn({
    required Vector2 pos,
    required PickupType pickupType,
    required double value,
  }) {
    position.setFrom(pos);
    type = pickupType;
    amount = value;
    active = true;
    priority = position.y.toInt();
  }

  void deactivate() {
    active = false;
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    switch (type) {
      case PickupType.ammo:
        canvas.drawRect(const Rect.fromLTWH(-4, -3, 8, 6), _ammoPaint);
        canvas.drawRect(const Rect.fromLTWH(-3, -2, 6, 2), _ammoTrim);
      case PickupType.xp:
        canvas.drawCircle(Offset.zero, 3.5, _xpPaint);
        canvas.drawCircle(Offset.zero, 1.5, _xpCore);
      case PickupType.shrineBlade:
        canvas.drawRect(const Rect.fromLTWH(-2, -8, 4, 16), _bladePaint);
        canvas.drawRect(const Rect.fromLTWH(-1, -6, 2, 12), _bladeCore);
    }
  }
}

/// Pre-allocated pool of pickups for zero-allocation drops.
class PickupPool extends Component {
  PickupPool({this.poolSize = 128});

  final int poolSize;
  late final List<Pickup> pickups;
  int _nextIndex = 0;

  @override
  Future<void> onLoad() async {
    pickups = List<Pickup>.generate(poolSize, (_) => Pickup(), growable: false);
    for (final p in pickups) {
      await add(p);
    }
  }

  void spawn({
    required Vector2 pos,
    required PickupType type,
    required double amount,
  }) {
    for (int i = 0; i < pickups.length; i++) {
      final idx = (_nextIndex + i) % pickups.length;
      if (!pickups[idx].active) {
        pickups[idx].spawn(pos: pos, pickupType: type, value: amount);
        _nextIndex = (idx + 1) % pickups.length;
        return;
      }
    }
  }

  void stepPickups(
    double worldDt, {
    required Vector2 playerPos,
    required void Function(PickupType type, double amount) onCollect,
  }) {
    final magnetR = GameConfig.pickupMagnetRadiusTiles * GameConfig.tileSize;
    final magnetR2 = magnetR * magnetR;
    const collectR2 = 14.0 * 14.0;

    for (int i = 0; i < pickups.length; i++) {
      final p = pickups[i];
      if (!p.active) continue;

      final dx = playerPos.x - p.position.x;
      final dy = playerPos.y - p.position.y;
      final d2 = dx * dx + dy * dy;

      if (d2 <= collectR2) {
        final t = p.type;
        final amt = p.amount;
        p.deactivate();
        onCollect(t, amt);
        continue;
      }

      if (d2 <= magnetR2 && d2 > 0.001) {
        final invDist = 1.0 / math.sqrt(d2);
        final step = GameConfig.pickupMagnetSpeed * worldDt;
        p.position.x += dx * invDist * step;
        p.position.y += dy * invDist * step;
        p.priority = p.position.y.toInt();
      }
    }
  }
}
