import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ronin_game/components/effects/rain_system.dart';
import 'package:ronin_game/components/effects/slice_arc.dart';
import 'package:ronin_game/components/enemies/shrine_boss.dart';
import 'package:ronin_game/components/pickups/pickup.dart';
import 'package:ronin_game/components/player/joystick_pad.dart';
import 'package:ronin_game/components/player/ronin_player.dart';
import 'package:ronin_game/components/sprites/directional_sheet.dart';
import 'package:ronin_game/components/weapons/bullet_pool.dart';
import 'package:ronin_game/components/weapons/katana.dart';
import 'package:ronin_game/components/weapons/m4_rifle.dart';
import 'package:ronin_game/config/game_config.dart';
import 'package:ronin_game/game/camera_controller.dart';
import 'package:ronin_game/game/ronin_game.dart';
import 'package:ronin_game/ui/hud_overlay.dart';
import 'package:ronin_game/ui/level_up_menu.dart';
import 'package:ronin_game/world/flow_field.dart';

void main() {
  test('GameConfig has valid positive dimensions', () {
    expect(GameConfig.viewportWidth, 320.0);
    expect(GameConfig.viewportHeight, 180.0);
    expect(GameConfig.tileSize, 32.0);
    expect(GameConfig.characterSize, 32.0);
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

  test('XP level-up opens customization menu and applies upgrades', () async {
    final game = RoninGame();
    game.m4Rifle = M4Rifle(bulletPool: BulletPool(poolSize: 8));
    game.katana = Katana(slicePool: SliceArcPool(poolSize: 4));
    game.player = RoninPlayer(
      position: Vector2(320, 320),
      m4: game.m4Rifle,
      katana: game.katana,
      flowField: FlowField(cols: 20, rows: 20, tileSize: 32),
    );

    game.gainXp(GameConfig.baseXpToLevel);
    expect(game.level, 2);
    expect(game.isLevelUpOpen, isTrue);
    expect(game.levelUpChoices.length, 3);

    final oldMag = game.m4Rifle.magSize;
    game.applyUpgrade(WeaponUpgrade.extendedMag);
    expect(game.isLevelUpOpen, isFalse);
    expect(game.m4Rifle.magSize, oldMag + GameConfig.upgradeExtMagBonus);

    final oldSliceDist = game.katana.sliceDistanceTiles;
    game.applyUpgrade(WeaponUpgrade.katanaSliceDistance);
    expect(
      game.katana.sliceDistanceTiles,
      oldSliceDist + GameConfig.upgradeKatanaDistanceBonusTiles,
    );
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
    final game = RoninGame();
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
  });
}
