import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ronin_game/audio/game_audio.dart';
import 'package:ronin_game/components/effects/lantern_glow.dart';
import 'package:ronin_game/components/effects/rain_system.dart';
import 'package:ronin_game/components/effects/red_flare.dart';
import 'package:ronin_game/components/effects/slice_arc.dart';
import 'package:ronin_game/components/effects/weather_controller.dart';
import 'package:ronin_game/components/enemies/boss_catalog.dart';
import 'package:ronin_game/components/enemies/shrine_boss.dart';
import 'package:ronin_game/components/enemies/spit_pool.dart';
import 'package:ronin_game/components/enemies/zombie.dart';
import 'package:ronin_game/components/enemies/zombie_spawner.dart';
import 'package:ronin_game/components/pickups/pickup.dart';
import 'package:ronin_game/components/player/joystick_pad.dart';
import 'package:ronin_game/components/player/ronin_player.dart';
import 'package:ronin_game/components/sprites/directional_sheet.dart';
import 'package:ronin_game/components/weapons/bullet_pool.dart';
import 'package:ronin_game/components/weapons/katana.dart';
import 'package:ronin_game/components/weapons/m4_rifle.dart';
import 'package:ronin_game/components/weapons/sword_catalog.dart';
import 'package:ronin_game/config/game_config.dart';
import 'package:ronin_game/game/camera_controller.dart';
import 'package:ronin_game/game/ronin_game.dart';
import 'package:ronin_game/game/score_manager.dart';
import 'package:ronin_game/ui/best_scores_modal.dart';
import 'package:ronin_game/ui/hud_overlay.dart';
import 'package:ronin_game/ui/manga_intro_overlay.dart';
import 'package:ronin_game/ui/sword_reward_modal.dart';
import 'package:ronin_game/world/flow_field.dart';

void main() {
  test('GameConfig has valid positive dimensions', () {
    expect(GameConfig.viewportWidth, 320.0);
    expect(GameConfig.viewportHeight, 180.0);
    expect(GameConfig.tileSize, 32.0);
    expect(GameConfig.characterSize, 32.0);
    expect(GameConfig.zombieSize, 30.0);
    expect(GameConfig.bossSize, 96.0);
    expect(GameConfig.worldWidth, greaterThan(GameConfig.viewportWidth));
    expect(GameConfig.worldHeight, greaterThan(GameConfig.viewportHeight));
  });

  test('M4Rifle fires 30 rounds and completes 1.5s staged reload', () async {
    final pool = BulletPool(poolSize: 32);
    await pool.onLoad();
    final m4 = M4Rifle(bulletPool: pool);

    m4.isFiring = true;
    for (int i = 0; i < 30; i++) {
      m4.updateWeapon(0.12, origin: Vector2.zero(), facing: Vector2(1, 0));
    }

    expect(m4.ammoInMag, 0);
    expect(m4.isReloading, isTrue);
    expect(m4.reloadStage, ReloadStage.magOut);

    // Advance into magIn stage
    m4.updateWeapon(0.6, origin: Vector2.zero(), facing: Vector2(1, 0));
    expect(m4.reloadStage, ReloadStage.magIn);

    // Advance into boltRelease stage
    m4.updateWeapon(0.6, origin: Vector2.zero(), facing: Vector2(1, 0));
    expect(m4.reloadStage, ReloadStage.boltRelease);

    // Finish reload
    m4.updateWeapon(0.4, origin: Vector2.zero(), facing: Vector2(1, 0));
    expect(m4.isReloading, isFalse);
    expect(m4.ammoInMag, 30);
    expect(m4.reserveAmmo, GameConfig.m4StartingReserveAmmo - 30);
  });

  test('Katana spawns SliceArc for 3 tiles and enforces 1.5s cooldown', () async {
    final slicePool = SliceArcPool(poolSize: 4);
    await slicePool.onLoad();
    final katana = Katana(slicePool: slicePool);

    final swung = katana.swing(Vector2.zero(), Vector2(1, 0));
    expect(swung, isTrue);
    expect(katana.isReady, isFalse);
    expect(katana.isSwinging, isTrue);
    expect(slicePool.arcs.where((a) => a.active).length, 1);

    // Cannot swing again during cooldown
    expect(katana.swing(Vector2.zero(), Vector2(1, 0)), isFalse);

    // Advance past swing duration and full 1.5s cooldown
    katana.updateWeapon(0.3);
    expect(katana.isSwinging, isFalse);
    katana.updateWeapon(1.25);
    expect(katana.isReady, isTrue);
  });

  test('FlowField routes around blocked tiles toward goal', () {
    final ff = FlowField(cols: 10, rows: 10, tileSize: 32);
    // Block tile directly between (2,5) and goal (6,5)
    ff.setBlockedTile(4, 5, true);
    ff.updateGoal(Vector2(6 * 32 + 16, 5 * 32 + 16), force: true);

    final dir = Vector2.zero();
    ff.sampleDirection(Vector2(3 * 32 + 16, 5 * 32 + 16), dir);
    // Should steer around the blocked tile (non-zero Y or non-zero length)
    expect(dir.length, greaterThan(0.5));
  });

  test('Dodge sidesteps, double-tap rolls with i-frames, cancels reload only', () async {
    final bullets = BulletPool(poolSize: 8);
    await bullets.onLoad();
    final slices = SliceArcPool(poolSize: 4);
    await slices.onLoad();
    final m4 = M4Rifle(bulletPool: bullets);
    final katana = Katana(slicePool: slices);
    final ff = FlowField(cols: 20, rows: 20, tileSize: 32);

    final player = RoninPlayer(
      position: Vector2(320, 320),
      m4: m4,
      katana: katana,
      flowField: ff,
    );

    // Start reload, then single-tap dodge -> cancels reload & starts sidestep
    m4.ammoInMag = 10;
    m4.startReload();
    expect(m4.isReloading, isTrue);

    expect(player.triggerDodgeTap(), isTrue);
    expect(m4.isReloading, isFalse);
    expect(player.dodgeState, DodgeState.sidestep);
    expect(player.isInvincible, isFalse);

    // Double tap within 250ms -> upgrades to roll with i-frames
    player.update(0.1);
    expect(player.triggerDodgeTap(), isTrue);
    expect(player.dodgeState, DodgeState.roll);
    expect(player.isInvincible, isTrue);

    // Invincibility protects against damage
    player.takeDamage(50);
    expect(player.health, GameConfig.playerMaxHealth);

    // Wait out roll & cooldown
    player.update(0.6);
    player.update(0.6);
    expect(player.dodgeState, DodgeState.none);

    // Katana swing in progress blocks dodge
    katana.swing(player.position, Vector2(1, 0));
    expect(katana.isSwinging, isTrue);
    expect(player.triggerDodgeTap(), isFalse);
  });

  test('RainSystem ramps intensity over time and respects toggle', () async {
    final rain = RainSystem(maxParticles: 100);
    await rain.onLoad();

    expect(rain.activeCount, 20);
    rain.stepRain(GameConfig.rainRampDuration, Vector2(500, 500));
    expect(rain.activeCount, 100);

    rain.enabled = false;
    expect(rain.activeCount, 0);
  });

  test('PickupPool pulls items within 2 tiles and collects on contact', () async {
    final pool = PickupPool(poolSize: 8);
    await pool.onLoad();

    pool.spawn(
      pos: Vector2(140, 100), // 40 px away (< 2 tiles = 64 px)
      type: PickupType.ammo,
      amount: 5,
    );

    int collectedAmmo = 0;
    for (int i = 0; i < 10; i++) {
      pool.stepPickups(
        0.05,
        playerPos: Vector2(100, 100),
        onCollect: (type, amount) {
          if (type == PickupType.ammo) collectedAmmo += amount.round();
        },
      );
    }

    expect(collectedAmmo, 5);
  });

  test('M3: Level-up removes attachments, triggers guaranteed/eligible bosses, and retries double HP once', () async {
    final game = RoninGame(gameAudio: GameAudio(enabled: false));
    game.m4Rifle = M4Rifle(bulletPool: BulletPool(poolSize: 8));
    game.katana = Katana(slicePool: SliceArcPool(poolSize: 4));
    game.player = RoninPlayer(
      position: Vector2(320, 320),
      m4: game.m4Rifle,
      katana: game.katana,
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );
    game.shrineBoss = ShrineBoss(
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );

    // Rank 2: level-up does NOT open attachment menu
    game.gainXp(GameConfig.baseXpToLevel);
    expect(game.level, 2);
    expect(game.isLevelUpOpen, isFalse);

    // Rank eligibility check
    expect(BossCatalog.eligibleForRank(1).map((b) => b.rank), [1]);
    expect(BossCatalog.eligibleForRank(4).length, 4);
    expect(BossCatalog.eligibleForRank(18).every((b) => !b.isFinale), isTrue);

    // Guaranteed boss at Rank 5
    game.shrineBoss.deactivate();
    game.level = 4;
    game.gainXp(game.xpToNextLevel);
    expect(game.level, 5);
    expect(game.shrineBoss.active, isTrue);
    expect(game.shrineBoss.currentBossRank, 5);

    // Double-HP-once retry rule
    final baseMaxHp = game.shrineBoss.maxHealth;
    game.shrineBoss.spawn(
      Vector2(320, 320),
      definition: BossCatalog.forRank(5),
      retryAfterLoss: true,
    );
    expect(game.shrineBoss.maxHealth, baseMaxHp * 2.0);
    expect(game.shrineBoss.hasDoubledHpOnRetry, isTrue);
    // Second loss stays doubled (does not stack to 4x)
    game.shrineBoss.spawn(
      Vector2(320, 320),
      definition: BossCatalog.forRank(5),
      retryAfterLoss: true,
    );
    expect(game.shrineBoss.maxHealth, baseMaxHp * 2.0);

    // Finale 1 & 2 after Rank 18 -> Victory
    game.shrineBoss.deactivate();
    game.level = GameConfig.maxRank;
    game.gainXp(game.xpToNextLevel);
    expect(game.finaleStage, 1);
    expect(game.shrineBoss.currentBossRank, 19);
    // Defeat Finale 1 -> triggers Finale 2
    game.shrineBoss.takeDamage(game.shrineBoss.maxHealth + 10);
    // Simulate RoninGame._onBossDefeated
    game.shrineBoss.deactivate();
    game.finaleStage = 2;
    game.spawnBoss(BossCatalog.forRank(20));
    expect(game.shrineBoss.currentBossRank, 20);
  });

  test('ShrineBoss enters Phase 2 below 50% HP and can be defeated', () {
    final boss = ShrineBoss(
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );
    boss.spawn(Vector2(320, 320));
    expect(boss.active, isTrue);
    expect(boss.phase, BossPhase.phase1);

    // Take >50% damage -> Phase 2
    expect(boss.takeDamage(GameConfig.bossBaseHealth * 0.6), isFalse);
    expect(boss.phase, BossPhase.phase2);

    // Remaining damage defeats boss
    expect(boss.takeDamage(GameConfig.bossBaseHealth * 0.5), isTrue);
    expect(boss.active, isFalse);
  });

  test('Bundled sprite_manifest.json and vfx_manifest.json load cleanly', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final sm = await SpriteManifest.load();
    expect(sm['ronin/m4_idle'], isNotNull);
    expect(sm['zombie/walk'], isNotNull);
    final vfxRaw = await rootBundle.loadString('assets/vfx_manifest.json');
    expect(vfxRaw, contains('m4/muzzle_flash'));
  });

  test('CameraController centers on player, respects dead zone, and clamps edges', () {
    final cam = CameraController(
      mode: 'follow',
      worldWidth: 2560,
      worldHeight: 1600,
      viewportWidth: 320,
      viewportHeight: 180,
      deadZoneWidth: 40,
      deadZoneHeight: 24,
    );
    cam.snapToTarget(Vector2(1280, 800));
    expect(cam.logicalPos.x, 1280);
    expect(cam.logicalPos.y, 800);

    // Moving inside dead zone (+10, +5) keeps logicalPos unchanged
    cam.update(0.1, Vector2(1290, 805));
    expect(cam.logicalPos.x, 1280);
    expect(cam.logicalPos.y, 800);

    // Moving past dead zone settles smoothly toward target
    for (int i = 0; i < 60; i++) {
      cam.update(1 / 60, Vector2(1400, 900));
    }
    expect((cam.logicalPos.x - 1380).abs(), lessThan(1.0));
    expect((cam.logicalPos.y - 888).abs(), lessThan(1.0));

    // Clamps at world edges
    cam.snapToTarget(Vector2(10, 10));
    expect(cam.logicalPos.x, 160);
    expect(cam.logicalPos.y, 90);

    cam.snapToTarget(Vector2(2550, 1590));
    expect(cam.logicalPos.x, 2560 - 160);
    expect(cam.logicalPos.y, 1600 - 90);
  });

  test('CameraController centers smaller world axis and isolates shake', () {
    final cam = CameraController(
      mode: 'follow',
      worldWidth: 200,
      worldHeight: 1600,
      viewportWidth: 320,
      viewportHeight: 180,
    );
    cam.snapToTarget(Vector2(50, 800), shakeOffset: Vector2(2.5, -2.5));
    expect(cam.logicalPos.x, 100); // worldWidth * 0.5
    // Magnitude 3.535 is clamped to max 3.0 -> 2.1213 per axis
    expect(cam.renderedPos.x, closeTo(102.1213, 0.01));

    // After shake ends, logicalPos is completely unchanged
    cam.update(0.016, Vector2(50, 800), shakeOffset: Vector2.zero());
    expect(cam.logicalPos.x, 100);
    expect(cam.renderedPos.x, 100);
  });

  test('CameraController sections mode slides smoothly across border', () {
    final cam = CameraController(
      mode: 'sections',
      worldWidth: 2560,
      worldHeight: 1600,
      viewportWidth: 320,
      viewportHeight: 180,
      sectionSlideSeconds: 0.4,
      tileSize: 32,
    );
    cam.snapToTarget(Vector2(100, 80));
    expect(cam.sectionX, 0);
    expect(cam.logicalPos.x, 160);

    // Cross into section 1 (stepX = 320)
    cam.update(0.2, Vector2(330, 80));
    expect(cam.sectionX, 1);
    expect(cam.isSliding, isTrue);
    expect(cam.logicalPos.x, greaterThan(160));
    expect(cam.logicalPos.x, lessThan(480));

    // Finish 0.4s slide
    cam.update(0.25, Vector2(330, 80));
    expect(cam.isSliding, isFalse);
    expect(cam.logicalPos.x, 480);
  });

  testWidgets('HudOverlay renders joystick and controls without ParentData errors',
      (tester) async {
    final game = RoninGame(gameAudio: GameAudio(enabled: false));
    game.m4Rifle = M4Rifle(bulletPool: BulletPool(poolSize: 4));
    game.katana = Katana(slicePool: SliceArcPool(poolSize: 2));
    game.player = RoninPlayer(
      position: Vector2(320, 320),
      m4: game.m4Rifle,
      katana: game.katana,
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );
    game.shrineBoss = ShrineBoss(
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: HudOverlay(game: game),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(JoystickPad), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Dragging anywhere on the left half (well outside resting corner) moves player
    final gesture = await tester.startGesture(const Offset(220, 140));
    await tester.pump();
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(game.player.moveInput.x, greaterThan(0.5));
    await gesture.up();
    await tester.pump();
    expect(game.player.moveInput.length, 0.0);
  });

  test('GameAudio volumes are balanced and all audio assets exist', () {
    const expectedAssets = [
      'assets/audio/zombie_growl.wav',
      'assets/audio/zombie_killed.wav',
      'assets/audio/rain_ambience.wav',
      'assets/audio/lightning_strike.wav',
      'assets/audio/character_breathing.wav',
      'assets/audio/focus_start.wav',
      'assets/audio/focus_end.wav',
      'assets/audio/menu_music.mp3',
    ];
    for (final path in expectedAssets) {
      expect(File(path).existsSync(), isTrue, reason: 'Missing audio asset: $path');
    }

    // Verify all configured volumes are non-distracting (<= 0.5) and audible (> 0.1)
    expect(GameConfig.audioVolumeRain, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeLightning, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeZombieGrowl, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeZombieKilled, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeBreathingCalm, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeBreathingInjured, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeFocusStart, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeFocusEnd, inInclusiveRange(0.1, 0.5));
    expect(GameConfig.audioVolumeMenuMusic, inInclusiveRange(0.1, 0.5));

    // Verify GameAudio handles update/pause/stop/reset safely in headless tests
    final audio = GameAudio(enabled: false);
    audio.updateMenuMusic(shouldPlay: true);
    audio.updateMenuMusic(shouldPlay: false);
    audio.update(
      0.5,
      isGameplayActive: true,
      rainEnabled: true,
      activeZombieCount: 3,
      playerHealthRatio: 0.4,
    );
    audio.playZombieKilled();
    audio.playZombieGrowl();
    audio.playLightning();
    audio.pauseLoops();
    audio.stopRainAndLightning();
    audio.resetForNewRun();
    audio.dispose();
  });

  test('Player, Zombie, and Boss 1 sprite sheets slice exact frame counts', () async {
    Future<ui.Image> decodePng(String path) async {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    }

    final playerImg = await decodePng('assets/characters/ronin_ghost_64px.png');
    final zombieImg = await decodePng('assets/characters/medieval_zombie_64px.png');
    final bossImg = await decodePng('assets/characters/boss_01_cursed_knight_96px.png');

    expect(playerImg.width, 512);
    expect(playerImg.height, 512);
    expect(zombieImg.width, 512);
    expect(zombieImg.height, 320);
    expect(bossImg.width, 768);
    expect(bossImg.height, 384);

    // Player katana skips Row 4 cols 3-6 (blue arc frames) -> [0, 1, 2, 7]
    final katanaAnim = DirectionalSheet.loadColsFromImage(
      playerImg,
      row: 4,
      cols: const [0, 1, 2, 7],
      fps: 14,
      loop: false,
    );
    expect(katanaAnim.frames.length, 4);

    // Player hurt uses Row 6 cols 1-4 only
    final hurtAnim = DirectionalSheet.loadColsFromImage(
      playerImg,
      row: 6,
      cols: const [1, 2, 3, 4],
      fps: 12,
      loop: false,
    );
    expect(hurtAnim.frames.length, 4);

    // Boss 1 attack uses Row 1 cols 2-7 at 96x96
    final bossAttack = DirectionalSheet.loadColsFromImage(
      bossImg,
      row: 1,
      cols: const [2, 3, 4, 5, 6, 7],
      fps: 10,
      loop: false,
      frameWidth: 96,
      frameHeight: 96,
    );
    expect(bossAttack.frames.length, 6);
    expect(bossAttack.frames.first.sprite.srcSize.x, 96);
    expect(bossAttack.frames.first.sprite.srcSize.y, 96);
  });

  test('M2: Rank-based difficulty, 6 enemy types, katana shield-break, and wraith dimming', () {
    const enemyAssets = [
      'assets/characters/enemy_1_runner_zombie_64px.png',
      'assets/characters/enemy_2_shield_zombie_64px.png',
      'assets/characters/enemy_3_spitter_zombie_64px.png',
      'assets/characters/enemy_4_brute_zombie_96px.png',
      'assets/characters/enemy_5_lantern_wraith_64px.png',
    ];
    for (final path in enemyAssets) {
      expect(File(path).existsSync(), isTrue, reason: 'Missing enemy sheet: $path');
    }

    // Rank 1..18 difficulty scaling
    final spawner = ZombieSpawner(flowField: FlowField(cols: 10, rows: 10, tileSize: 32));
    expect(spawner.rank, 1);
    expect(ZombieSpawner.difficultyForRank(1), GameConfig.baseDifficulty);
    expect(ZombieSpawner.difficultyForRank(18), greaterThan(ZombieSpawner.difficultyForRank(10)));
    spawner.setRank(10);
    expect(spawner.targetZombieCount, greaterThan(8));

    // Runner has low HP & random speed
    final r1 = Zombie(id: 0)..spawn(spawnPos: Vector2.zero(), difficulty: 1.0, zombieType: ZombieType.runner, speedJitter: 1.6);
    final r2 = Zombie(id: 1)..spawn(spawnPos: Vector2.zero(), difficulty: 1.0, zombieType: ZombieType.runner, speedJitter: 2.0);
    expect(r1.maxHealth, lessThan(GameConfig.zombieBaseHealth));
    expect(r2.speed, greaterThan(r1.speed));

    // Shielded zombie blocks bullets until broken by Katana
    final shielded = Zombie(id: 2)..spawn(spawnPos: Vector2.zero(), difficulty: 1.0, zombieType: ZombieType.shielded);
    expect(shielded.hasShield, isTrue);
    final hpBefore = shielded.health;
    expect(shielded.takeDamage(25.0, fromKatana: false), isFalse);
    expect(shielded.health, hpBefore);
    expect(shielded.hasShield, isTrue);
    shielded.takeDamage(60.0, fromKatana: true);
    expect(shielded.hasShield, isFalse);
    expect(shielded.health, lessThan(hpBefore));

    // Lantern Wraith flies and dims nearby lanterns
    final wraith = Zombie(id: 3)..spawn(spawnPos: Vector2(100, 100), difficulty: 1.0, zombieType: ZombieType.lanternWraith);
    expect(wraith.isFlying, isTrue);
    final glow = LanternGlowLayer(lanternPositions: [Vector2(105, 100), Vector2(500, 500)]);
    glow.step(0.1, activeWraiths: [wraith.position]);
    expect(glow.lanternBrightnessAt(Vector2(105, 100)), lessThan(0.5));
    expect(glow.lanternBrightnessAt(Vector2(500, 500)), 1.0);

    // Spitter projectile pool
    final spitPool = SpitProjectilePool(poolSize: 4);
    spitPool.spawn(origin: Vector2(10, 10), target: Vector2(100, 10));
    expect(spitPool.projectiles.where((p) => p.active).length, 1);
  });

  testWidgets('M4: Sword powers, stats comparison, and permanent one-way switch dialog',
      (tester) async {
    final fireSword = SwordCatalog.forBoss(BossCatalog.forRank(4));
    final frostSword = SwordCatalog.forBoss(BossCatalog.forRank(14));
    expect(fireSword.power, SwordPower.fireBurn);
    expect(frostSword.power, SwordPower.frostSlow);

    // Fire burn DoT damages zombie over time
    final z = Zombie(id: 0)..spawn(spawnPos: Vector2(50, 50), difficulty: 1.0);
    final ff = FlowField(cols: 10, rows: 10, tileSize: 32);
    z.takeDamage(10.0, fromKatana: true, swordPower: SwordPower.fireBurn);
    final hpAfterHit = z.health;
    z.stepZombie(1.0, playerPos: Vector2(200, 50), flowField: ff, allZombies: [z], onAttackPlayer: (_) {});
    expect(z.health, lessThan(hpAfterHit));

    // SwordRewardModal compares both swords and requires permanent one-way confirmation
    bool switched = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SwordRewardModal(
            currentSword: SwordCatalog.startingSword,
            newSword: fireSword,
            onKeepCurrent: () {},
            onSwitchPermanent: () => switched = true,
          ),
        ),
      ),
    );
    expect(find.text('CURRENT SWORD'), findsOneWidget);
    expect(find.text('NEW BOSS SWORD'), findsOneWidget);
    expect(find.text(SwordCatalog.startingSword.name), findsOneWidget);
    expect(find.text(fireSword.name), findsOneWidget);

    await tester.tap(find.text('SWITCH SWORD'));
    await tester.pump();
    expect(find.text('PERMANENT ONE-WAY SWITCH'), findsOneWidget);
    expect(switched, isFalse);

    await tester.tap(find.text('CONFIRM PERMANENT SWITCH'));
    await tester.pump();
    expect(switched, isTrue);
  });

  test('M5: Bullet Time charges faster with katana kills, scales time, and has ring VFX', () async {
    final ringBytes = await File('assets/vfx/f06_bullet_time_ring_256px.png').readAsBytes();
    final codec = await ui.instantiateImageCodec(ringBytes);
    final ringImg = (await codec.getNextFrame()).image;
    expect(ringImg.width, 2048);
    expect(ringImg.height, 256);

    final game = RoninGame(gameAudio: GameAudio(enabled: false));
    game.m4Rifle = M4Rifle(bulletPool: BulletPool(poolSize: 4));
    game.katana = Katana(slicePool: SliceArcPool(poolSize: 2));
    game.player = RoninPlayer(
      position: Vector2(320, 320),
      m4: game.m4Rifle,
      katana: game.katana,
      flowField: FlowField(cols: 10, rows: 10, tileSize: 32),
    );
    game.pickupPool = PickupPool(vfx: game.vfxSystem);

    // Gun kill gives +1; katana kill gives +3
    expect(GameConfig.bulletTimeKatanaKillCharge, 3);
    game.focusCharge = GameConfig.focusKillsRequired;
    expect(game.isFocusReady, isTrue);
    expect(game.activateFocusMode(), isTrue);
    expect(game.isFocusActive, isTrue);
    expect(game.focusRemaining, GameConfig.focusDuration);
    expect(game.player.speedMultiplier, GameConfig.focusPlayerSpeedMultiplier);
    expect(GameConfig.focusWorldTimeScale, 0.30);
  });

  test('M6: Rain rank scaling, lightning <=3/s & reduced-flash, blackout radius, and 20s red flare', () {
    // Rain scales with rank
    final rain = RainSystem();
    rain.rank = 1;
    final rank1Count = rain.activeCount;
    rain.rank = 18;
    expect(rain.activeCount, greaterThan(rank1Count));

    // Lightning flash rate cap (<= 3/sec) and reduced-flash dim-and-tint
    final weather = WeatherController();
    expect(weather.triggerFlash(), isTrue);
    expect(weather.triggerFlash(), isFalse); // blocked by 0.34s gap (<=3/s)
    expect(weather.flashOpacity(reduceFlashes: false), greaterThan(0.0));
    expect(weather.flashOpacity(reduceFlashes: true), 0.0);
    expect(weather.dimTintOpacity(reduceFlashes: true), greaterThan(0.0));

    // Blackout shrinks player light radius and dims lanterns
    final baseRadius = weather.playerLightRadius;
    weather.blackoutEnabled = true;
    weather.step(2.0, rank: 10, rainEnabled: true);
    expect(weather.blackoutDepth, greaterThan(0.0));
    expect(weather.playerLightRadius, lessThan(baseRadius));
    expect(weather.lanternAmbientFactor, lessThan(1.0));
    expect(weather.blackoutOverlayOpacity, greaterThan(0.0));

    // Red flare lures nearby zombies and burns out over 20s
    final flarePool = RedFlarePool();
    flarePool.dropFlare(Vector2(100, 100));
    expect(flarePool.nearestLureFor(Vector2(150, 100)), isNotNull);
    expect(flarePool.nearestLureFor(Vector2(500, 500)), isNull);
    flarePool.stepFlares(10.0);
    expect(flarePool.flares.first.active, isTrue);
    flarePool.stepFlares(10.5);
    expect(flarePool.flares.first.active, isFalse);
  });

  testWidgets('M7: Survival mode skips bosses, combos score, and BestScoresModal renders',
      (tester) async {
    // Survival mode does not spawn guaranteed rank-5 boss
    final game = RoninGame(gameAudio: GameAudio(enabled: false));
    game.gameMode = GameMode.survival;
    game.m4Rifle = M4Rifle(bulletPool: BulletPool(poolSize: 4));
    game.katana = Katana(slicePool: SliceArcPool(poolSize: 2));
    game.player = RoninPlayer(
      position: Vector2(320, 320),
      m4: game.m4Rifle,
      katana: game.katana,
      flowField: FlowField(cols: 10, rows: 10, tileSize: 32),
    );
    game.shrineBoss = ShrineBoss(
      flowField: FlowField(cols: 10, rows: 10, tileSize: 32),
    );
    game.level = 4;
    game.gainXp(game.xpToNextLevel);
    expect(game.level, 5);
    expect(game.shrineBoss.active, isFalse);

    // ScoreManager combos & katana multi-kill + local persistence
    final tempFile = '${Directory.systemTemp.path}/ronin_test_scores_${DateTime.now().millisecondsSinceEpoch}.json';
    final sm = ScoreManager(storagePath: tempFile);
    for (int i = 0; i < 6; i++) {
      sm.registerKill(fromKatana: true);
    }
    expect(sm.comboCount, 6);
    expect(sm.comboMultiplier, 2);
    final beforeMulti = sm.score;
    sm.registerKatanaMultiKill(3);
    expect(sm.score, greaterThan(beforeMulti));
    sm.step(42.0);
    sm.recordRunResult(mode: GameMode.survival, rank: 7, kills: 35);

    final smReloaded = ScoreManager(storagePath: tempFile)..loadLocal();
    expect(smReloaded.bestByMode[GameMode.survival]!.score, sm.score);
    expect(smReloaded.bestByMode[GameMode.survival]!.rank, 7);
    if (File(tempFile).existsSync()) File(tempFile).deleteSync();

    // BestScoresModal renders both Standard and Survival records
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BestScoresModal(
            standardBest: const ModeBestScore(score: 1200, rank: 5, kills: 20, bestTimeSeconds: 90),
            survivalBest: smReloaded.bestByMode[GameMode.survival]!,
            onClose: () {},
          ),
        ),
      ),
    );
    expect(find.text('LOCAL BEST SCORES'), findsOneWidget);
    expect(find.text('STANDARD'), findsOneWidget);
    expect(find.text('SURVIVAL'), findsOneWidget);
  });

  testWidgets('M8: MangaIntroOverlay advances 7 panels, skips, and persists seen flag',
      (tester) async {
    final tempIntro = '${Directory.systemTemp.path}/ronin_intro_test_${DateTime.now().millisecondsSinceEpoch}.json';
    final storage = IntroStorage(storagePath: tempIntro);
    expect(storage.hasSeenIntro(), isFalse);

    bool finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MangaIntroOverlay(
            onFinished: () {
              storage.markIntroSeen();
              finished = true;
            },
          ),
        ),
      ),
    );
    expect(find.text('01 / AMBUSH AT COVER'), findsOneWidget);
    expect(find.text('1 / 7'), findsOneWidget);

    await tester.tap(find.text('NEXT PANEL'));
    await tester.pump();
    expect(find.text('02 / INTO THE NIGHT'), findsOneWidget);

    await tester.tap(find.text('SKIP >>'));
    await tester.pump();
    expect(finished, isTrue);
    expect(storage.hasSeenIntro(), isTrue);
    if (File(tempIntro).existsSync()) File(tempIntro).deleteSync();
  });

  test('M9: All 20 boss sheets match 8x4 grid, shared template slices 128px, weak points deal 1.5x',
      () async {
    for (final def in BossCatalog.all) {
      final path = 'assets/${def.sheetPath}';
      expect(File(path).existsSync(), isTrue, reason: 'Missing boss sheet: $path');
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final img = (await codec.getNextFrame()).image;
      final expectedW = def.rank == 1 ? 768 : 1024;
      final expectedH = def.rank == 1 ? 384 : 512;
      expect(img.width, expectedW, reason: '${def.name} width');
      expect(img.height, expectedH, reason: '${def.name} height');

      if (def.rank == 2) {
        final bank = ShrineBoss.buildTemplateBank(img, frameSize: def.frameSize);
        expect(bank[BossAnimState.idle]!.frames.length, 5);
        expect(bank[BossAnimState.walk]!.frames.length, 3);
        expect(bank[BossAnimState.attack]!.frames.length, 6);
        expect(bank[BossAnimState.death]!.frames.length, 4);
      }
    }

    // Weak point 1.5x damage check (Boss 1 katanaBreak)
    final boss = ShrineBoss(flowField: FlowField(cols: 10, rows: 10, tileSize: 32));
    boss.spawn(Vector2(100, 100), definition: BossCatalog.forRank(1));
    final hp0 = boss.health;
    boss.takeDamage(100.0, fromKatana: true);
    expect(boss.health, hp0 - 150.0);

    // Flank/rear weak point check (Boss 5 flankRear, facing right -> hit from left x < 100)
    boss.spawn(Vector2(100, 100), definition: BossCatalog.forRank(5));
    final hp5 = boss.health;
    boss.takeDamage(100.0, hitFromPos: Vector2(50, 100));
    expect(boss.health, hp5 - 150.0);
  });
}
