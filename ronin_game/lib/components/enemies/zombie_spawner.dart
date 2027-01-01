import 'dart:math' as math;

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../game/ronin_game.dart';
import '../../world/flow_field.dart';
import '../sprites/directional_sheet.dart';
import 'zombie.dart';

/// Manages the pre-allocated Zombie pool and spawns waves outside the
/// visible viewport based on player [rank] (1..18) rather than elapsed time.
class ZombieSpawner extends Component {
  ZombieSpawner({required this.flowField, math.Random? rng})
      : _rng = rng ?? math.Random();

  final FlowField flowField;
  final math.Random _rng;

  late final List<Zombie> zombies;
  int rank = 1;
  double difficulty = GameConfig.baseDifficulty;
  double _spawnTimer = 0;

  final Vector2 _spawnScratch = Vector2.zero();
  final List<Vector2> activeWraithPositions = <Vector2>[];

  int get activeCount {
    int count = 0;
    for (int i = 0; i < zombies.length; i++) {
      if (zombies[i].active) count++;
    }
    return count;
  }

  /// Difficulty scalar driven strictly by [rank] (1..18).
  static double difficultyForRank(int r) {
    final clamped = r.clamp(1, GameConfig.maxRank);
    return GameConfig.baseDifficulty + (clamped - 1) * GameConfig.difficultyPerRank;
  }

  /// Target concurrent zombies scaled by [rank].
  int get targetZombieCount =>
      (8 + (rank - 1) * 5).clamp(8, GameConfig.maxActiveZombies);

  void setRank(int newRank) {
    rank = newRank.clamp(1, GameConfig.maxRank);
    difficulty = difficultyForRank(rank);
  }

  /// Picks a [ZombieType] weighted by the current [rank].
  /// Runners and shielded zombies appear more often at higher ranks.
  ZombieType pickTypeForRank(int r, [double? rollOverride]) {
    final clamped = r.clamp(1, GameConfig.maxRank);
    final t = (clamped - 1) / (GameConfig.maxRank - 1);

    final wRunner = 0.15 + 0.17 * t;
    final wShielded = clamped >= 2 ? (0.08 + 0.12 * t) : 0.0;
    final wSpitter = clamped >= 3 ? (0.08 + 0.06 * t) : 0.0;
    final wBrute = clamped >= 4 ? (0.05 + 0.05 * t) : 0.0;
    final wWraith = clamped >= 5 ? (0.06 + 0.06 * t) : 0.0;
    final wStandard =
        (1.0 - wRunner - wShielded - wSpitter - wBrute - wWraith).clamp(0.10, 1.0);

    final total = wStandard + wRunner + wShielded + wSpitter + wBrute + wWraith;
    final roll = (rollOverride ?? _rng.nextDouble()) * total;

    double acc = wStandard;
    if (roll < acc) return ZombieType.standard;
    acc += wRunner;
    if (roll < acc) return ZombieType.runner;
    acc += wShielded;
    if (roll < acc) return ZombieType.shielded;
    acc += wSpitter;
    if (roll < acc) return ZombieType.spitter;
    acc += wBrute;
    if (roll < acc) return ZombieType.brute;
    return ZombieType.lanternWraith;
  }

  @override
  Future<void> onLoad() async {
    final rg = findGame() as RoninGame?;
    Map<ZombieType, Map<ZombieAnimState, SpriteAnimation>>? allBanks;
    if (rg != null) {
      final stdSheet = await rg.images.load('characters/medieval_zombie_64px.png');
      final runnerSheet =
          await rg.images.load('characters/enemy_1_runner_zombie_64px.png');
      final shieldSheet =
          await rg.images.load('characters/enemy_2_shield_zombie_64px.png');
      final spitterSheet =
          await rg.images.load('characters/enemy_3_spitter_zombie_64px.png');
      final bruteSheet =
          await rg.images.load('characters/enemy_4_brute_zombie_96px.png');
      final wraithSheet =
          await rg.images.load('characters/enemy_5_lantern_wraith_64px.png');

      allBanks = {
        ZombieType.standard: {
          ZombieAnimState.idle: DirectionalSheet.loadRowFromImage(
              stdSheet, row: 0, frames: 8, fps: 7, loop: true),
          ZombieAnimState.walk: DirectionalSheet.loadRowFromImage(
              stdSheet, row: 1, frames: 8, fps: 9, loop: true),
          ZombieAnimState.attack: DirectionalSheet.loadRowFromImage(
              stdSheet, row: 2, frames: 8, fps: 12, loop: false),
          ZombieAnimState.hit: DirectionalSheet.loadRowFromImage(
              stdSheet, row: 3, frames: 8, fps: 12, loop: false),
          ZombieAnimState.death: DirectionalSheet.loadRowFromImage(
              stdSheet, row: 4, frames: 8, fps: 10, loop: false),
        },
        ZombieType.runner: {
          ZombieAnimState.idle: DirectionalSheet.loadColsFromImage(
              runnerSheet, row: 1, cols: const [3, 4], fps: 6, loop: true),
          ZombieAnimState.walk: DirectionalSheet.loadColsFromImage(
              runnerSheet, row: 0, cols: const [0, 1, 2, 3, 4, 5], fps: 13, loop: true),
          ZombieAnimState.attack: DirectionalSheet.loadColsFromImage(
              runnerSheet, row: 1, cols: const [0, 1, 2], fps: 12, loop: false),
          ZombieAnimState.hit: DirectionalSheet.loadColsFromImage(
              runnerSheet, row: 0, cols: const [6], fps: 10, loop: false),
          ZombieAnimState.death: DirectionalSheet.loadColsFromImage(
              runnerSheet, row: 0, cols: const [7], fps: 10, loop: false),
        },
        ZombieType.shielded: {
          ZombieAnimState.idle: DirectionalSheet.loadColsFromImage(
              shieldSheet, row: 0, cols: const [6, 7], fps: 6, loop: true),
          ZombieAnimState.walk: DirectionalSheet.loadColsFromImage(
              shieldSheet, row: 0, cols: const [0, 1, 2, 3, 4, 5], fps: 8, loop: true),
          ZombieAnimState.attack: DirectionalSheet.loadColsFromImage(
              shieldSheet, row: 1, cols: const [0, 1, 2], fps: 11, loop: false),
          ZombieAnimState.hit: DirectionalSheet.loadColsFromImage(
              shieldSheet, row: 1, cols: const [3, 4], fps: 10, loop: false),
          ZombieAnimState.death: DirectionalSheet.loadColsFromImage(
              shieldSheet, row: 1, cols: const [5, 6, 7], fps: 9, loop: false),
        },
        ZombieType.spitter: {
          ZombieAnimState.idle: DirectionalSheet.loadColsFromImage(
              spitterSheet, row: 0, cols: const [6, 7], fps: 6, loop: true),
          ZombieAnimState.walk: DirectionalSheet.loadColsFromImage(
              spitterSheet, row: 0, cols: const [0, 1, 2, 3, 4, 5], fps: 9, loop: true),
          ZombieAnimState.attack: DirectionalSheet.loadColsFromImage(
              spitterSheet, row: 1, cols: const [0, 1], fps: 10, loop: false),
          ZombieAnimState.hit: DirectionalSheet.loadColsFromImage(
              spitterSheet, row: 1, cols: const [2, 3], fps: 10, loop: false),
          ZombieAnimState.death: DirectionalSheet.loadColsFromImage(
              spitterSheet, row: 1, cols: const [4, 5, 6, 7], fps: 9, loop: false),
        },
        ZombieType.brute: {
          ZombieAnimState.idle: DirectionalSheet.loadColsFromImage(
              bruteSheet, row: 0, cols: const [6, 7], fps: 5, loop: true,
              frameWidth: 96, frameHeight: 96),
          ZombieAnimState.walk: DirectionalSheet.loadColsFromImage(
              bruteSheet, row: 0, cols: const [0, 1, 2, 3, 4, 5], fps: 7, loop: true,
              frameWidth: 96, frameHeight: 96),
          ZombieAnimState.attack: DirectionalSheet.loadColsFromImage(
              bruteSheet, row: 1, cols: const [0, 1, 2], fps: 9, loop: false,
              frameWidth: 96, frameHeight: 96),
          ZombieAnimState.hit: DirectionalSheet.loadColsFromImage(
              bruteSheet, row: 1, cols: const [3, 4], fps: 10, loop: false,
              frameWidth: 96, frameHeight: 96),
          ZombieAnimState.death: DirectionalSheet.loadColsFromImage(
              bruteSheet, row: 1, cols: const [5, 6, 7], fps: 8, loop: false,
              frameWidth: 96, frameHeight: 96),
        },
        ZombieType.lanternWraith: {
          ZombieAnimState.idle: DirectionalSheet.loadColsFromImage(
              wraithSheet, row: 0, cols: const [0, 1, 2, 3], fps: 7, loop: true),
          ZombieAnimState.walk: DirectionalSheet.loadRowFromImage(
              wraithSheet, row: 0, frames: 8, fps: 9, loop: true),
          ZombieAnimState.attack: DirectionalSheet.loadColsFromImage(
              wraithSheet, row: 1, cols: const [0, 1, 2], fps: 11, loop: false),
          ZombieAnimState.hit: DirectionalSheet.loadColsFromImage(
              wraithSheet, row: 1, cols: const [3, 4], fps: 10, loop: false),
          ZombieAnimState.death: DirectionalSheet.loadColsFromImage(
              wraithSheet, row: 1, cols: const [5, 6, 7], fps: 9, loop: false),
        },
      };
    }

    zombies = List<Zombie>.generate(
      GameConfig.maxActiveZombies,
      (i) => Zombie(id: i),
      growable: false,
    );
    for (final z in zombies) {
      if (allBanks != null) {
        z.bindSharedAnimations(allBanks, rg?.vfxSystem);
      }
      await add(z);
    }
  }

  void updateSpawner(
    double dt, {
    required Vector2 cameraCenter,
    required Vector2 playerPos,
    required void Function(double dmg) onAttackPlayer,
    void Function(Vector2 origin, Vector2 target, double dmg)? onSpit,
    Vector2? Function(Vector2 pos)? flareLureLookup,
  }) {
    activeWraithPositions.clear();
    int live = 0;
    for (int i = 0; i < zombies.length; i++) {
      final z = zombies[i];
      if (!z.active) continue;
      live++;
      if (z.isAlive && z.type == ZombieType.lanternWraith) {
        activeWraithPositions.add(z.position);
      }
      z.stepZombie(
        dt,
        playerPos: playerPos,
        flowField: flowField,
        allZombies: zombies,
        onAttackPlayer: onAttackPlayer,
        onSpit: onSpit,
        flareLurePos: flareLureLookup?.call(z.position),
      );
    }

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
      case 0:
        sx = camCenter.x + (_rng.nextDouble() * 2 - 1) * halfW;
        sy = camCenter.y - halfH;
      case 1:
        sx = camCenter.x + (_rng.nextDouble() * 2 - 1) * halfW;
        sy = camCenter.y + halfH;
      case 2:
        sx = camCenter.x - halfW;
        sy = camCenter.y + (_rng.nextDouble() * 2 - 1) * halfH;
      default:
        sx = camCenter.x + halfW;
        sy = camCenter.y + (_rng.nextDouble() * 2 - 1) * halfH;
    }

    sx = sx.clamp(GameConfig.tileSize, GameConfig.worldWidth - GameConfig.tileSize);
    sy = sy.clamp(GameConfig.tileSize, GameConfig.worldHeight - GameConfig.tileSize);
    final chosenType = pickTypeForRank(rank);
    if (chosenType != ZombieType.lanternWraith && flowField.isBlockedWorld(sx, sy)) {
      return;
    }

    for (int i = 0; i < zombies.length; i++) {
      if (!zombies[i].active) {
        _spawnScratch.setValues(sx, sy);
        zombies[i].spawn(
          spawnPos: _spawnScratch,
          difficulty: difficulty,
          zombieType: chosenType,
        );
        return;
      }
    }
  }

  void spawnNear(Vector2 center, {int count = 2}) {
    int spawned = 0;
    for (int i = 0; i < zombies.length && spawned < count; i++) {
      if (!zombies[i].active) {
        final angle = _rng.nextDouble() * math.pi * 2;
        final sx = (center.x + math.cos(angle) * 28)
            .clamp(GameConfig.tileSize, GameConfig.worldWidth - GameConfig.tileSize);
        final sy = (center.y + math.sin(angle) * 28)
            .clamp(GameConfig.tileSize, GameConfig.worldHeight - GameConfig.tileSize);
        if (!flowField.isBlockedWorld(sx, sy)) {
          _spawnScratch.setValues(sx, sy);
          zombies[i].spawn(
            spawnPos: _spawnScratch,
            difficulty: difficulty,
            zombieType: ZombieType.standard,
          );
          spawned++;
        }
      }
    }
  }
}
