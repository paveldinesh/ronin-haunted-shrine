import 'dart:math' as math;

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../game/ronin_game.dart';
import '../../world/flow_field.dart';
import '../sprites/directional_sheet.dart';
import 'zombie.dart';

/// Manages the pre-allocated Zombie pool and spawns waves just outside the
/// visible viewport based on a single [difficulty] scalar.
class ZombieSpawner extends Component {
  ZombieSpawner({required this.flowField});

  final FlowField flowField;
  final math.Random _rng = math.Random();

  late final List<Zombie> zombies;
  double difficulty = GameConfig.baseDifficulty;
  double _spawnTimer = 0;

  final Vector2 _spawnScratch = Vector2.zero();

  int get activeCount {
    int count = 0;
    for (int i = 0; i < zombies.length; i++) {
      if (zombies[i].active) count++;
    }
    return count;
  }

  /// Target concurrent zombies scaled by [difficulty].
  int get targetZombieCount =>
      (8 + (difficulty - 1.0) * 18).round().clamp(8, GameConfig.maxActiveZombies);

  @override
  Future<void> onLoad() async {
    final rg = findGame() as RoninGame?;
    Map<ZombieAnimState, List<SpriteAnimation>>? sharedBank;
    if (rg != null) {
      final manifest = rg.spriteManifest;
      sharedBank = {
        ZombieAnimState.idle: await DirectionalSheet.loadFromManifest(
          rg,
          manifest,
          'zombie/idle',
        ),
        ZombieAnimState.walk: await DirectionalSheet.loadFromManifest(
          rg,
          manifest,
          'zombie/walk',
        ),
        ZombieAnimState.attack: await DirectionalSheet.loadFromManifest(
          rg,
          manifest,
          'zombie/attack',
        ),
        ZombieAnimState.hit: await DirectionalSheet.loadFromManifest(
          rg,
          manifest,
          'zombie/hit',
        ),
        ZombieAnimState.death: await DirectionalSheet.loadFromManifest(
          rg,
          manifest,
          'zombie/death',
        ),
      };
    }

    zombies = List<Zombie>.generate(
      GameConfig.maxActiveZombies,
      (i) => Zombie(id: i),
      growable: false,
    );
    for (final z in zombies) {
      if (sharedBank != null) {
        z.bindSharedAnimations(sharedBank, rg?.vfxSystem);
      }
      await add(z);
    }
  }

  void updateSpawner(
    double dt, {
    required Vector2 cameraCenter,
    required Vector2 playerPos,
    required void Function(double dmg) onAttackPlayer,
  }) {
    // Single difficulty scalar ramps smoothly over time
    difficulty += (GameConfig.difficultyRampPerMinute / 60.0) * dt;

    // Update active zombies and count in a single pass
    int live = 0;
    for (int i = 0; i < zombies.length; i++) {
      final z = zombies[i];
      if (!z.active) continue;
      live++;
      z.stepZombie(
        dt,
        playerPos: playerPos,
        flowField: flowField,
        allZombies: zombies,
        onAttackPlayer: onAttackPlayer,
      );
    }

    // Spawn gradually outside the visible screen on all 4 sides
    _spawnTimer -= dt;
    final spawnInterval = (0.9 / difficulty).clamp(0.12, 0.9);
    if (_spawnTimer <= 0 && live < targetZombieCount) {
      _spawnTimer = spawnInterval;
      _spawnAroundViewport(cameraCenter);
    }
  }

  void _spawnAroundViewport(Vector2 camCenter) {
    final halfW = GameConfig.viewportWidth * 0.5 + 24;
    final halfH = GameConfig.viewportHeight * 0.5 + 24;
    final side = _rng.nextInt(4);

    double sx;
    double sy;
    switch (side) {
      case 0: // Top
        sx = camCenter.x + (_rng.nextDouble() * 2 - 1) * halfW;
        sy = camCenter.y - halfH;
      case 1: // Bottom
        sx = camCenter.x + (_rng.nextDouble() * 2 - 1) * halfW;
        sy = camCenter.y + halfH;
      case 2: // Left
        sx = camCenter.x - halfW;
        sy = camCenter.y + (_rng.nextDouble() * 2 - 1) * halfH;
      default: // Right
        sx = camCenter.x + halfW;
        sy = camCenter.y + (_rng.nextDouble() * 2 - 1) * halfH;
    }

    sx = sx.clamp(GameConfig.tileSize, GameConfig.worldWidth - GameConfig.tileSize);
    sy = sy.clamp(GameConfig.tileSize, GameConfig.worldHeight - GameConfig.tileSize);
    if (flowField.isBlockedWorld(sx, sy)) return;

    for (int i = 0; i < zombies.length; i++) {
      if (!zombies[i].active) {
        _spawnScratch.setValues(sx, sy);
        zombies[i].spawn(spawnPos: _spawnScratch, difficulty: difficulty);
        return;
      }
    }
  }

  void spawnNear(Vector2 center, {int count = 2}) {
    int spawned = 0;
    for (int i = 0; i < zombies.length && spawned < count; i++) {
      if (!zombies[i].active) {
        final ox = (_rng.nextDouble() * 2 - 1) * 44;
        final oy = (_rng.nextDouble() * 2 - 1) * 44;
        final sx = (center.x + ox)
            .clamp(GameConfig.tileSize, GameConfig.worldWidth - GameConfig.tileSize);
        final sy = (center.y + oy)
            .clamp(GameConfig.tileSize, GameConfig.worldHeight - GameConfig.tileSize);
        if (flowField.isBlockedWorld(sx, sy)) continue;
        _spawnScratch.setValues(sx, sy);
        zombies[i].spawn(spawnPos: _spawnScratch, difficulty: difficulty);
        spawned++;
      }
    }
  }
}
