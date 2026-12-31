import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../effects/vfx_system.dart';

enum PickupType { ammo, xp, shrineBlade }

/// Pooled pickup item (ammo, XP orb, or Shrine Blade) with 2-tile magnet pull.
class Pickup extends PositionComponent {
  Pickup({required this.pool}) : super(size: Vector2.all(14), anchor: Anchor.center);

  final PickupPool pool;
  bool active = false;
  bool magnetTriggered = false;
  PickupType type = PickupType.ammo;
  double amount = 0;

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _fallbackAmmo = Paint()..color = const Color(0xFFFFB300);
  static final Paint _fallbackXp = Paint()..color = const Color(0xFF4DD0E1);
  static final Paint _fallbackBlade = Paint()..color = const Color(0xFFAB47BC);

  void spawn({
    required Vector2 pos,
    required PickupType pickupType,
    required double value,
  }) {
    position.setFrom(pos);
    type = pickupType;
    amount = value;
    magnetTriggered = false;
    active = true;
    priority = position.y.toInt();
  }

  void deactivate() {
    active = false;
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    final sprite = pool.spriteFor(type);
    if (sprite != null) {
      final sz = type == PickupType.shrineBlade ? 20.0 : 14.0;
      sprite.render(
        canvas,
        position: Vector2(-sz * 0.5, -sz * 0.5),
        size: Vector2.all(sz),
        overridePaint: _spritePaint,
      );
      return;
    }

    switch (type) {
      case PickupType.ammo:
        canvas.drawRect(const Rect.fromLTWH(-4, -3, 8, 6), _fallbackAmmo);
      case PickupType.xp:
        canvas.drawCircle(Offset.zero, 3.5, _fallbackXp);
      case PickupType.shrineBlade:
        canvas.drawRect(const Rect.fromLTWH(-2, -8, 4, 16), _fallbackBlade);
    }
  }
}

/// Pre-allocated pool of pickups for zero-allocation drops.
class PickupPool extends Component {
  PickupPool({this.poolSize = 128, this.vfx});

  final int poolSize;
  final VfxSystem? vfx;
  late final List<Pickup> pickups;
  int _nextIndex = 0;

  Sprite? _ammoSprite;
  Sprite? _xpSprite;
  Sprite? _bladeSprite;

  Sprite? spriteFor(PickupType type) => switch (type) {
        PickupType.ammo => _ammoSprite,
        PickupType.xp => _xpSprite,
        PickupType.shrineBlade => _bladeSprite,
      };

  @override
  Future<void> onLoad() async {
    final g = findGame();
    if (g != null) {
      try {
        _ammoSprite = Sprite(await g.images.load('pickups/ammo.png'));
        _xpSprite = Sprite(await g.images.load('pickups/xp.png'));
        _bladeSprite = Sprite(await g.images.load('pickups/shrine_blade.png'));
      } catch (_) {
        // Headless test fallback
      }
    }

    pickups = List<Pickup>.generate(
      poolSize,
      (_) => Pickup(pool: this),
      growable: false,
    );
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
        if (!p.magnetTriggered) {
          p.magnetTriggered = true;
          vfx?.spawn(
            'pickups/magnet_pull',
            position: p.position,
            displaySize: 22,
            priority: VfxPriority.pickups,
          );
        }
        final invDist = 1.0 / math.sqrt(d2);
        final step = GameConfig.pickupMagnetSpeed * worldDt;
        p.position.x += dx * invDist * step;
        p.position.y += dy * invDist * step;
        p.priority = p.position.y.toInt();
      }
    }
  }
}
