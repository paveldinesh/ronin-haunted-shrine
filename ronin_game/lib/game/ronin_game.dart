import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import '../audio/game_audio.dart';
import '../components/effects/camera_debug_overlay.dart';
import '../components/effects/lantern_glow.dart';
import '../components/effects/rain_system.dart';
import '../components/effects/red_flare.dart';
import '../components/effects/slice_arc.dart';
import '../components/effects/vfx_system.dart';
import '../components/effects/weather_controller.dart';
import '../components/enemies/boss_catalog.dart';
import '../components/enemies/shrine_boss.dart';
import '../components/enemies/spit_pool.dart';
import '../components/enemies/zombie_spawner.dart';
import '../components/pickups/pickup.dart';
import '../components/player/ronin_player.dart';
import '../components/sprites/directional_sheet.dart';
import '../components/weapons/bullet_pool.dart';
import '../components/weapons/katana.dart';
import '../components/weapons/m4_rifle.dart';
import '../components/weapons/sword_catalog.dart';
import '../config/game_config.dart';
import '../ui/level_up_menu.dart';
import '../world/flow_field.dart';
import '../world/shrine_world.dart';
import 'camera_controller.dart';
import 'score_manager.dart';

enum GameResult { playing, victory, defeat }

/// Main FlameGame coordinator for the Ronin Zombie game.
class RoninGame extends FlameGame {
  RoninGame({GameAudio? gameAudio}) : gameAudio = gameAudio ?? GameAudio();

  late final SpriteManifest spriteManifest;
  late final FlowField flowField;
  late final ShrineWorld shrineWorld;
  late final BulletPool bulletPool;
  late final SliceArcPool sliceArcPool;
  late final PickupPool pickupPool;
  late final M4Rifle m4Rifle;
  late final Katana katana;
  late final RoninPlayer player;
  late final ZombieSpawner zombieSpawner;
  late final SpitProjectilePool spitPool;
  late final ShrineBoss shrineBoss;
  late final LanternGlowLayer lanternGlowLayer;
  late final RainSystem rainSystem;
  late final CameraDebugOverlay cameraDebugOverlay;
  final VfxSystem vfxSystem = VfxSystem();
  final CameraController cameraController = CameraController();
  final GameAudio gameAudio;
  final WeatherController weatherController = WeatherController();
  final RedFlarePool redFlarePool = RedFlarePool();
  final ScoreManager scoreManager = ScoreManager();
  GameMode gameMode = GameMode.standard;
  double flareCooldown = 0.0;
  bool get isFlareReady => flareCooldown <= 0;
  double get flareCooldownProgress => (flareCooldown / 10.0).clamp(0.0, 1.0);

  final math.Random _rng = math.Random();
  int kills = 0;

  // Progression & Boss state
  bool isLoadedReady = false;
  String? loadError;
  bool isStarted = false;
  bool isPaused = false;
  bool hasSavedRun = false;
  bool rainEnabled = true;
  bool reduceFlashes = false;
  bool debugCamera = GameConfig.debugCameraOverlayDefault;
  bool isCustomLayoutOpen = false;
  bool _customLayoutFromMainMenu = false;
  Offset joystickOffset = Offset.zero;
  final Map<String, Offset> controlOffsets = {};
  final Map<String, double> controlScales = {};
  String? selectedLayoutControl;
  double damageFlashOpacity = 0.0;
  int level = 1;
  double xp = 0;
  double xpToNextLevel = GameConfig.baseXpToLevel;
  bool isLevelUpOpen = false;
  List<UpgradeOption> levelUpChoices = const [];
  bool bossSpawned = false;
  bool bossDefeated = false;
  bool hasShrineBlade = false;
  int finaleStage = 0; // 0 = none, 1 = Finale 1 (Boss 19), 2 = Finale 2 (Boss 20)
  BossDefinition? _activeBossDef;
  SwordDefinition? pendingSwordReward;
  GameResult gameResult = GameResult.playing;

  double get xpProgress => (xp / xpToNextLevel).clamp(0.0, 1.0);

  // Focus Mode state
  int focusCharge = 0;
  bool isFocusActive = false;
  double focusRemaining = 0;

  double viewportWidth = GameConfig.viewportWidth;
  double viewportHeight = GameConfig.viewportHeight;

  bool get isFocusReady =>
      !isFocusActive && focusCharge >= GameConfig.focusKillsRequired;
  double get focusChargeProgress =>
      (focusCharge / GameConfig.focusKillsRequired).clamp(0.0, 1.0);

  /// Notifies the Flutter HUD when state changes.
  final ValueNotifier<int> hudTick = ValueNotifier<int>(0);
  double _hudSyncTimer = 0;

  void _syncViewfinder() {
    camera.viewfinder.position = Vector2(
      cameraController.renderedPos.x,
      cameraController.renderedPos.y,
    );
    if (isLoadedReady) {
      shrineWorld.updateCullingBounds(
        cameraController.logicalPos,
        viewportWidth,
        viewportHeight,
      );
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.y > 0 && size.x > 0) {
      final nextH = GameConfig.viewportHeight;
      final nextW = (nextH * (size.x / size.y))
          .roundToDouble()
          .clamp(GameConfig.viewportWidth, GameConfig.maxViewportWidth);
      if (nextW != viewportWidth || nextH != viewportHeight) {
        viewportHeight = nextH;
        viewportWidth = nextW;
        cameraController.viewportWidth = viewportWidth;
        cameraController.viewportHeight = viewportHeight;
        camera.viewport = FixedResolutionViewport(
          resolution: Vector2(viewportWidth, viewportHeight),
        );
        if (isLoadedReady) {
          cameraController.snapToTarget(player.cameraTarget);
          _syncViewfinder();
        }
      }
    }
  }

  @override
  Future<void> onLoad() async {
    try {
      images.prefix = 'assets/';
      await gameAudio.init();
      scoreManager.loadLocal();
      spriteManifest = await SpriteManifest.load();
      await vfxSystem.loadManifest(this);

      camera.viewport = FixedResolutionViewport(
        resolution: Vector2(viewportWidth, viewportHeight),
      );

      flowField = FlowField();
      shrineWorld = ShrineWorld(flowField: flowField);
      await world.add(shrineWorld);
      for (final prop in shrineWorld.depthProps) {
        await world.add(prop);
      }

      await world.add(vfxSystem);

      pickupPool = PickupPool(vfx: vfxSystem);
      await world.add(pickupPool);

      bulletPool = BulletPool();
      await world.add(bulletPool);

      sliceArcPool = SliceArcPool(vfx: vfxSystem);
      await world.add(sliceArcPool);

      m4Rifle = M4Rifle(bulletPool: bulletPool, vfx: vfxSystem);
      await world.add(m4Rifle);

      katana = Katana(slicePool: sliceArcPool, vfx: vfxSystem);
      await world.add(katana);

      final startPos = shrineWorld.playerSpawn.clone();
      player = RoninPlayer(
        position: startPos,
        m4: m4Rifle,
        katana: katana,
        flowField: flowField,
        isBlockedAt: (x, y) => shrineWorld.isBlockedForActor(x, y, radius: 7.0),
        vfx: vfxSystem,
        onDamaged: () {
          damageFlashOpacity = 0.85;
          hudTick.value++;
        },
        isRainEnabled: () => rainEnabled,
      );
      player.cameraTarget.setValues(
        startPos.x,
        startPos.y + GameConfig.playerTorsoOffsetY,
      );
      await world.add(player);

      zombieSpawner = ZombieSpawner(flowField: flowField);
      await world.add(zombieSpawner);

      spitPool = SpitProjectilePool();
      await world.add(spitPool);

      shrineBoss = ShrineBoss(flowField: flowField);
      await world.add(shrineBoss);

      flowField.updateGoal(startPos, force: true);

      await world.add(_WeaponFxLayer(player: player, m4: m4Rifle, katana: katana));

      lanternGlowLayer = LanternGlowLayer(
        lanternPositions: shrineWorld.lanternPositions,
      );
      await world.add(lanternGlowLayer);
      await world.add(redFlarePool);

      rainSystem = RainSystem();
      rainSystem.enabled = rainEnabled;
      await world.add(rainSystem);

      cameraDebugOverlay = CameraDebugOverlay(
        cameraController: cameraController,
        getPlayerTarget: () => player.cameraTarget,
      )..enabled = debugCamera;
      await world.add(cameraDebugOverlay);

      cameraController.viewportWidth = viewportWidth;
      cameraController.viewportHeight = viewportHeight;
      cameraController.snapToTarget(player.cameraTarget);
      camera.viewfinder.anchor = Anchor.center;
      isLoadedReady = true;
      _syncViewfinder();
      gameAudio.updateMenuMusic(shouldPlay: !isStarted);
      hudTick.value++;
    } catch (e, st) {
      loadError = '$e';
      debugPrint('RoninGame.onLoad failed: $e\n$st');
      hudTick.value++;
    }
  }

  @override
  void update(double dt) {
    if (!isStarted ||
        isPaused ||
        isLevelUpOpen ||
        pendingSwordReward != null ||
        isCustomLayoutOpen ||
        gameResult != GameResult.playing) {
      gameAudio.pauseLoops();
      return;
    }

    if (damageFlashOpacity > 0) {
      damageFlashOpacity = (damageFlashOpacity - dt * 4.0).clamp(0.0, 1.0);
    }

    // Update Focus Mode timer & player speed multiplier
    if (isFocusActive) {
      focusRemaining -= dt;
      if (focusRemaining <= 0) {
        isFocusActive = false;
        focusRemaining = 0;
        player.speedMultiplier = 1.0;
        vfxSystem.spawn(
          'focus/focus_exit',
          position: player.position,
          displaySize: 52,
          priority: VfxPriority.focus,
        );
        gameAudio.playFocusEnd();
        hudTick.value++;
      } else {
        player.speedMultiplier = GameConfig.focusPlayerSpeedMultiplier;
      }
    } else {
      player.speedMultiplier = 1.0;
    }

    // Player, camera, and HUD run at normal dt (player moves/dodges/reloads at 1.5x internally)
    super.update(dt);

    final worldDt = dt * (isFocusActive ? GameConfig.focusWorldTimeScale : 1.0);

    // Camera updates with unscaled real dt and keeps shake separate from logicalPos
    cameraController.update(
      dt,
      player.cameraTarget,
      shakeOffset: vfxSystem.shakeOffset,
    );
    final logCam = cameraController.logicalPos;
    _syncViewfinder();

    // World entities & effects run at worldDt (30% during Focus Mode)
    scoreManager.step(dt);
    if (flareCooldown > 0) {
      flareCooldown = (flareCooldown - dt).clamp(0.0, 10.0);
    }
    weatherController.step(
      dt,
      rank: level,
      rainEnabled: rainEnabled,
      onWarningStart: gameAudio.playLightning,
    );
    bulletPool.stepBullets(worldDt);
    sliceArcPool.stepArcs(worldDt);
    redFlarePool.stepFlares(worldDt);
    lanternGlowLayer.ambientDimFactor = weatherController.lanternAmbientFactor;
    lanternGlowLayer.step(
      worldDt,
      activeWraiths: zombieSpawner.activeWraithPositions,
    );
    rainSystem.rank = level;
    rainSystem.stepRain(
      worldDt,
      logCam,
      vpWidth: viewportWidth,
      vpHeight: viewportHeight,
    );
    vfxSystem.step(
      dt,
      worldDt,
      dt * player.speedMultiplier,
      camCenter: logCam,
      vpWidth: viewportWidth,
      vpHeight: viewportHeight,
    );

    flowField.updateGoal(player.position);
    zombieSpawner.updateSpawner(
      worldDt,
      cameraCenter: logCam,
      playerPos: player.position,
      onAttackPlayer: player.takeDamage,
      onSpit: (origin, target, dmg) => spitPool.spawn(
        origin: origin,
        target: target,
        damage: dmg,
      ),
      flareLureLookup: redFlarePool.nearestLureFor,
    );
    spitPool.stepProjectiles(
      worldDt,
      playerPos: player.position,
      isBlocked: flowField.isBlockedWorld,
      onHitPlayer: player.takeDamage,
    );
    shrineBoss.stepBoss(
      worldDt,
      playerPos: player.position,
      onAttackPlayer: player.takeDamage,
      onSummonMinions: (pos) => zombieSpawner.spawnNear(pos, count: 2),
    );

    pickupPool.stepPickups(
      worldDt,
      playerPos: player.position,
      onCollect: _handlePickup,
    );

    _resolveCombatCollisions();

    if (player.health <= 0 && gameResult == GameResult.playing) {
      if (shrineBoss.active) {
        // Boss retry rule: respawn player before fight; boss doubles HP once, then stays doubled.
        player.health = player.maxHealth;
        player.moveInput.setZero();
        m4Rifle.isFiring = false;
        if (isLoadedReady) {
          player.position.setFrom(shrineWorld.playerSpawn);
          player.cameraTarget.setValues(
            player.position.x,
            player.position.y + GameConfig.playerTorsoOffsetY,
          );
          cameraController.snapToTarget(player.cameraTarget);
          _syncViewfinder();
          spitPool.clearAll();
        }
        shrineBoss.spawn(
          isLoadedReady ? shrineWorld.bossSpawn.clone() : shrineBoss.position.clone(),
          definition: _activeBossDef,
          retryAfterLoss: true,
        );
        hudTick.value++;
      } else {
        gameResult = GameResult.defeat;
        m4Rifle.isFiring = false;
        gameAudio.pauseLoops();
        scoreManager.recordRunResult(mode: gameMode, rank: level, kills: kills);
        hudTick.value++;
      }
    } else {
      gameAudio.update(
        dt,
        isGameplayActive: true,
        rainEnabled: rainEnabled,
        activeZombieCount: zombieSpawner.activeCount,
        playerHealthRatio:
            player.maxHealth > 0 ? player.health / player.maxHealth : 0.0,
      );
    }

    _hudSyncTimer += dt;
    if (_hudSyncTimer >= 0.05) {
      _hudSyncTimer = 0;
      hudTick.value++;
    }
  }

  void _handlePickup(PickupType type, double amount) {
    switch (type) {
      case PickupType.ammo:
        m4Rifle.reserveAmmo += amount.round();
        vfxSystem.spawn(
          'pickups/ammo_collect',
          position: player.position,
          displaySize: 24,
          priority: VfxPriority.pickups,
        );
      case PickupType.xp:
        vfxSystem.spawn(
          'pickups/xp_collect',
          position: player.position,
          displaySize: 24,
          priority: VfxPriority.pickups,
        );
        gainXp(amount);
      case PickupType.shrineBlade:
        hasShrineBlade = true;
        gameResult = GameResult.victory;
        m4Rifle.isFiring = false;
        vfxSystem.spawn(
          'pickups/special_collect',
          position: player.position,
          displaySize: 56,
          priority: VfxPriority.focus,
        );
    }
    hudTick.value++;
  }

  void gainXp(double amount) {
    xp += amount;
    if (xp >= xpToNextLevel) {
      xp -= xpToNextLevel;
      if (level < GameConfig.maxRank) {
        level++;
        if (isLoadedReady) {
          zombieSpawner.setRank(level);
        }
        xpToNextLevel = (xpToNextLevel * GameConfig.xpPerLevelScale).roundToDouble();
        vfxSystem.spawn(
          'pickups/level_up',
          position: player.position,
          displaySize: 56,
          priority: VfxPriority.focus,
        );
        if (gameMode == GameMode.standard && !shrineBoss.active) {
          if (GameConfig.guaranteedBossRanks.contains(level)) {
            spawnBoss(BossCatalog.forRank(level));
          } else if (_rng.nextDouble() < GameConfig.bossRandomTriggerChance) {
            final pool = BossCatalog.eligibleForRank(level);
            if (pool.isNotEmpty) {
              spawnBoss(pool[_rng.nextInt(pool.length)]);
            }
          }
        }
      } else if (gameMode == GameMode.standard &&
          finaleStage == 0 &&
          !shrineBoss.active) {
        // After Rank 18 in Standard mode, trigger Finale Boss 1 (Boss 19).
        finaleStage = 1;
        spawnBoss(BossCatalog.forRank(19));
      }
    }
    hudTick.value++;
  }

  void applyUpgrade(WeaponUpgrade upgrade) {
    // Weapon attachment upgrades removed in Milestone 3; kept as no-op for compatibility.
    isLevelUpOpen = false;
    levelUpChoices = const [];
    hudTick.value++;
  }

  void spawnBoss([BossDefinition? definition]) {
    final def = definition ?? BossCatalog.forRank(1);
    bossSpawned = true;
    _activeBossDef = def;
    final pos = isLoadedReady ? shrineWorld.bossSpawn.clone() : Vector2(320, 320);
    shrineBoss.spawn(pos, definition: def);
    hudTick.value++;
  }

  void _onBossDefeated() {
    bossDefeated = true;
    if (finaleStage == 1) {
      finaleStage = 2;
      spawnBoss(BossCatalog.forRank(20));
    } else if (finaleStage == 2) {
      hasShrineBlade = true;
      gameResult = GameResult.victory;
      m4Rifle.isFiring = false;
      gameAudio.pauseLoops();
      scoreManager.recordRunResult(mode: gameMode, rank: level, kills: kills);
    } else if (gameMode == GameMode.standard && _activeBossDef != null) {
      pendingSwordReward = SwordCatalog.forBoss(_activeBossDef!);
      m4Rifle.isFiring = false;
      player.moveInput.setZero();
    }
    hudTick.value++;
  }

  void keepCurrentSword() {
    pendingSwordReward = null;
    hudTick.value++;
  }

  void switchSwordPermanently() {
    final reward = pendingSwordReward;
    if (reward == null) return;
    katana.equipSword(reward);
    pendingSwordReward = null;
    hudTick.value++;
  }

  void _onZombieKilled(Vector2 pos, {bool fromKatana = false}) {
    kills++;
    scoreManager.registerKill(fromKatana: fromKatana);
    gameAudio.playZombieKilled();
    if (!isFocusActive && focusCharge < GameConfig.focusKillsRequired) {
      final gain = fromKatana ? GameConfig.bulletTimeKatanaKillCharge : 1;
      focusCharge = (focusCharge + gain).clamp(0, GameConfig.focusKillsRequired);
    }
    // Always drop an XP orb
    pickupPool.spawn(pos: pos, type: PickupType.xp, amount: GameConfig.xpPerZombie);
    // 40% chance to drop 5 rounds of ammo
    if (_rng.nextDouble() <= GameConfig.zombieAmmoDropChance) {
      pickupPool.spawn(
        pos: Vector2(pos.x + 8, pos.y + 4),
        type: PickupType.ammo,
        amount: GameConfig.ammoDropAmount.toDouble(),
      );
    }
  }

  void _resolveCombatCollisions() {
    final bullets = bulletPool.bullets;
    final arcs = sliceArcPool.arcs;
    final zombies = zombieSpawner.zombies;
    const zombieHitR = 14.0;
    const zombieHitR2 = zombieHitR * zombieHitR;

    for (int bi = 0; bi < bullets.length; bi++) {
      final b = bullets[bi];
      if (!b.active) continue;
      if (shrineBoss.active) {
        final bdx = b.position.x - shrineBoss.position.x;
        final bdy = b.position.y - shrineBoss.position.y;
        if (bdx * bdx + bdy * bdy <= 28.0 * 28.0) {
          b.deactivate();
          if (shrineBoss.takeDamage(b.damage, hitFromPos: b.position)) {
            _onBossDefeated();
          }
          continue;
        }
      }
      for (int zi = 0; zi < zombies.length; zi++) {
        final z = zombies[zi];
        if (!z.isAlive) continue;
        final dx = b.position.x - z.position.x;
        final dy = b.position.y - z.position.y;
        if (dx * dx + dy * dy <= zombieHitR2) {
          b.deactivate();
          vfxSystem.spawn(
            'm4/enemy_impact',
            position: Vector2(b.position.x, b.position.y - 4),
            displaySize: 22,
            priority: VfxPriority.playerCombat,
          );
          if (z.takeDamage(b.damage)) {
            _onZombieKilled(z.position);
          }
          break;
        }
      }
    }

    for (int ai = 0; ai < arcs.length; ai++) {
      final arc = arcs[ai];
      if (!arc.active) continue;
      final hitR = arc.halfWidth + 10.0;
      final hitR2 = hitR * hitR;
      if (shrineBoss.active && !arc.hitIds.contains(-999)) {
        final bdx = arc.position.x - shrineBoss.position.x;
        final bdy = arc.position.y - shrineBoss.position.y;
        final bossHitR = arc.halfWidth + 24.0;
        if (bdx * bdx + bdy * bdy <= bossHitR * bossHitR) {
          arc.hitIds.add(-999);
          if (shrineBoss.takeDamage(
            arc.damage,
            fromKatana: true,
            hitFromPos: player.position,
          )) {
            _onBossDefeated();
          }
        }
      }
      int katanaSwingKills = 0;
      for (int zi = 0; zi < zombies.length; zi++) {
        final z = zombies[zi];
        if (!z.isAlive || arc.hitIds.contains(z.id)) continue;
        final dx = arc.position.x - z.position.x;
        final dy = arc.position.y - z.position.y;
        if (dx * dx + dy * dy <= hitR2) {
          arc.hitIds.add(z.id);
          vfxSystem.spawn(
            'katana/slice_impact',
            position: Vector2(z.position.x, z.position.y - 6),
            displaySize: 28,
            angle: arc.angle,
            priority: VfxPriority.playerCombat,
          );
          if (z.takeDamage(
            arc.damage,
            fromKatana: true,
            swordPower: katana.currentSword.power,
          )) {
            if (katana.currentSword.power == SwordPower.crimsonLifesteal) {
              player.health = (player.health + 4.0).clamp(0.0, player.maxHealth);
            }
            katanaSwingKills++;
            _onZombieKilled(z.position, fromKatana: true);
          }
        }
      }
      if (katanaSwingKills >= 2) {
        scoreManager.registerKatanaMultiKill(katanaSwingKills);
      }
    }
  }

  bool activateFocusMode() {
    if (!isFocusReady) return false;
    focusCharge = 0;
    isFocusActive = true;
    focusRemaining = GameConfig.focusDuration;
    player.speedMultiplier = GameConfig.focusPlayerSpeedMultiplier;
    vfxSystem.spawn(
      'focus/bullet_time_ring',
      position: player.position,
      displaySize: 128,
      priority: VfxPriority.focus,
      usePlayerTime: true,
    );
    vfxSystem.spawn(
      'focus/focus_enter',
      position: player.position,
      displaySize: 64,
      priority: VfxPriority.focus,
    );
    gameAudio.playFocusStart();
    hudTick.value++;
    return true;
  }

  void setMoveInput(Vector2 input) {
    player.moveInput.setFrom(input);
  }

  void setAimInput(Vector2 input) {
    player.aimInput.setFrom(input);
  }

  void setFiring(bool firing) {
    m4Rifle.isFiring = firing;
  }

  void triggerReload() {
    m4Rifle.startReload();
  }

  void triggerRifleMelee() {
    if (!m4Rifle.triggerMelee(player.position, player.aimDir)) return;
    final dir = player.aimDir;
    final zombies = zombieSpawner.zombies;
    const range2 = GameConfig.m4MeleeRange * GameConfig.m4MeleeRange;
    for (int i = 0; i < zombies.length; i++) {
      final z = zombies[i];
      if (!z.isAlive) continue;
      final dx = z.position.x - player.position.x;
      final dy = z.position.y - player.position.y;
      final d2 = dx * dx + dy * dy;
      if (d2 <= range2 && (dx * dir.x + dy * dir.y) >= 0) {
        if (z.takeDamage(GameConfig.m4MeleeDamage, fromKatana: true)) {
          _onZombieKilled(z.position);
        }
      }
    }
  }

  void triggerKatana() {
    katana.swing(player.position, player.aimDir);
  }

  void triggerDodge() {
    player.triggerDodgeTap();
  }

  bool triggerRedFlare() {
    if (!isFlareReady) return false;
    flareCooldown = 10.0;
    redFlarePool.dropFlare(player.position);
    hudTick.value++;
    return true;
  }

  void toggleBlackout() {
    weatherController.blackoutEnabled = !weatherController.blackoutEnabled;
    hudTick.value++;
  }

  void setBrightness(double value) {
    weatherController.userBrightness = value.clamp(0.5, 1.5);
    hudTick.value++;
  }

  void toggleRain() {
    rainEnabled = !rainEnabled;
    if (isLoadedReady) {
      rainSystem.enabled = rainEnabled;
    }
    if (!rainEnabled) {
      gameAudio.stopRainAndLightning();
    }
    hudTick.value++;
  }

  void toggleReduceFlashes() {
    reduceFlashes = !reduceFlashes;
    vfxSystem.reduceFlashes = reduceFlashes;
    hudTick.value++;
  }

  void toggleDebugCamera() {
    debugCamera = !debugCamera;
    if (isLoadedReady) {
      cameraDebugOverlay.enabled = debugCamera;
    }
    hudTick.value++;
  }

  void toggleCameraMode() {
    cameraController.mode =
        cameraController.mode == 'follow' ? 'sections' : 'follow';
    if (isLoadedReady) {
      cameraController.snapToTarget(player.cameraTarget);
      _syncViewfinder();
    }
    hudTick.value++;
  }

  void openCustomLayout({bool fromMainMenu = false}) {
    if (fromMainMenu && !isLoadedReady) return;
    _customLayoutFromMainMenu = fromMainMenu;
    if (fromMainMenu) {
      isStarted = true;
    }
    isPaused = false;
    isCustomLayoutOpen = true;
    hudTick.value++;
  }

  void closeCustomLayout() {
    isCustomLayoutOpen = false;
    selectedLayoutControl = null;
    if (_customLayoutFromMainMenu) {
      _customLayoutFromMainMenu = false;
      isStarted = false;
    }
    hudTick.value++;
  }

  Offset controlOffset(String id) => controlOffsets[id] ?? Offset.zero;
  double controlScale(String id) => controlScales[id] ?? 1.0;

  void resetCustomLayout() {
    joystickOffset = Offset.zero;
    controlOffsets.clear();
    controlScales.clear();
    selectedLayoutControl = null;
    hudTick.value++;
  }

  void startRun({GameMode mode = GameMode.standard}) {
    if (!isLoadedReady) return;
    gameMode = mode;
    restartRun();
    isStarted = true;
    isPaused = false;
    hasSavedRun = true;
    gameAudio.updateMenuMusic(shouldPlay: false);
    hudTick.value++;
  }

  void continueRun() {
    if (!isLoadedReady || !hasSavedRun || gameResult != GameResult.playing) return;
    isStarted = true;
    isPaused = false;
    gameAudio.updateMenuMusic(shouldPlay: false);
    hudTick.value++;
  }

  void togglePause() {
    if (!isStarted || isLevelUpOpen || gameResult != GameResult.playing) return;
    isPaused = !isPaused;
    if (isPaused) {
      m4Rifle.isFiring = false;
      player.moveInput.setZero();
      gameAudio.pauseLoops();
    }
    hudTick.value++;
  }

  void returnToMainMenu() {
    isStarted = false;
    isPaused = false;
    m4Rifle.isFiring = false;
    player.moveInput.setZero();
    gameAudio.pauseLoops();
    gameAudio.updateMenuMusic(shouldPlay: true);
    hudTick.value++;
  }

  void restartRun() {
    kills = 0;
    level = 1;
    xp = 0;
    xpToNextLevel = GameConfig.baseXpToLevel;
    isLevelUpOpen = false;
    levelUpChoices = const [];
    bossSpawned = false;
    bossDefeated = false;
    hasShrineBlade = false;
    finaleStage = 0;
    _activeBossDef = null;
    pendingSwordReward = null;
    gameResult = GameResult.playing;

    focusCharge = 0;
    isFocusActive = false;
    focusRemaining = 0;

    player.health = player.maxHealth;
    player.position.setFrom(shrineWorld.playerSpawn);
    player.cameraTarget.setValues(
      player.position.x,
      player.position.y + GameConfig.playerTorsoOffsetY,
    );
    player.moveInput.setZero();
    player.aimInput.setZero();
    cameraController.snapToTarget(player.cameraTarget);
    _syncViewfinder();

    m4Rifle
      ..magSize = GameConfig.m4MagSize
      ..ammoInMag = GameConfig.m4MagSize
      ..reserveAmmo = GameConfig.m4StartingReserveAmmo
      ..damage = GameConfig.m4Damage
      ..bulletRange = GameConfig.m4BulletRange
      ..bulletSpeed = GameConfig.m4BulletSpeed
      ..hasScope = false
      ..hasSuppressor = false
      ..isFiring = false
      ..cancelReload();

    katana.resetToStarter();

    for (final z in zombieSpawner.zombies) {
      z.deactivate();
    }
    zombieSpawner.setRank(1);
    spitPool.clearAll();
    shrineBoss.deactivate();
    for (final b in bulletPool.bullets) {
      b.deactivate();
    }
    for (final a in sliceArcPool.arcs) {
      a.deactivate();
    }
    for (final p in pickupPool.pickups) {
      p.deactivate();
    }
    vfxSystem.clearAll();
    redFlarePool.clearAll();
    weatherController.reset();
    scoreManager.resetRun();
    flareCooldown = 0.0;
    damageFlashOpacity = 0.0;

    flowField.updateGoal(player.position, force: true);
    gameAudio.resetForNewRun();
    hudTick.value++;
  }

  @override
  void onRemove() {
    gameAudio.dispose();
    super.onRemove();
  }
}

class _WeaponFxLayer extends Component {
  _WeaponFxLayer({
    required this.player,
    required this.m4,
    required this.katana,
  }) : super(priority: 999999);

  final RoninPlayer player;
  final M4Rifle m4;
  final Katana katana;

  @override
  void render(Canvas canvas) {
    m4.renderWorldFx(canvas, player.position, player.aimDir);
    katana.renderSwingFx(canvas, player.position);
  }
}
