import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../effects/slice_arc.dart';
import '../effects/vfx_system.dart';
import 'sword_catalog.dart';

/// Special Katana melee weapon: 1.5s cooldown, spawns a crescent SliceArc & VFX.
class Katana extends Component {
  Katana({required this.slicePool, this.vfx});

  final SliceArcPool slicePool;
  final VfxSystem? vfx;

  static const double swingDuration = 0.22;

  SwordDefinition currentSword = SwordCatalog.startingSword;
  double sliceDistanceTiles = GameConfig.katanaSliceDistanceTiles;
  double damage = GameConfig.katanaSliceDamage;
  double cooldownDuration = GameConfig.katanaCooldown;

  void equipSword(SwordDefinition sword) {
    currentSword = sword;
    damage = sword.damage;
    sliceDistanceTiles = sword.sliceDistanceTiles;
    cooldownDuration = sword.cooldown;
  }

  void resetToStarter() {
    equipSword(SwordCatalog.startingSword);
    _cooldownTimer = 0;
    _swingTimer = 0;
  }

  double _cooldownTimer = 0;
  double _swingTimer = 0;
  final Vector2 _swingDir = Vector2(1, 0);

  bool get isReady => _cooldownTimer <= 0;
  bool get isSwinging => _swingTimer > 0;

  double get cooldownProgress =>
      (_cooldownTimer / cooldownDuration).clamp(0.0, 1.0);

  bool swing(Vector2 origin, Vector2 facing) {
    if (!isReady || isSwinging) return false;

    _cooldownTimer = cooldownDuration;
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

    vfx?.spawn(
      'katana/swing_arc',
      position: Vector2(origin.x + _swingDir.x * 10, origin.y - 6 + _swingDir.y * 10),
      displaySize: 60,
      angle: math.atan2(_swingDir.y, _swingDir.x),
      priority: VfxPriority.playerCombat,
      usePlayerTime: true,
    );
    vfx?.triggerShake(1.3, 0.07);
    return true;
  }

  void updateWeapon(double dt) {
    if (_cooldownTimer > 0) {
      _cooldownTimer = (_cooldownTimer - dt).clamp(0.0, cooldownDuration);
    }
    if (_swingTimer > 0) {
      _swingTimer = (_swingTimer - dt).clamp(0.0, swingDuration);
    }
  }

  void renderSwingFx(Canvas canvas, Vector2 playerPos) {
    // Handled by VfxSystem ('katana/swing_arc') to prevent overlapping old/new FX
  }
}
