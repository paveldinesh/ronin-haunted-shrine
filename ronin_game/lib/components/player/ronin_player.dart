import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../game/ronin_game.dart';
import '../../world/flow_field.dart';
import '../effects/vfx_system.dart';
import '../sprites/directional_sheet.dart';
import '../weapons/katana.dart';
import '../weapons/m4_rifle.dart';

enum DodgeState { none, sidestep, roll }

enum RoninAnimState {
  idle,
  walk,
  runAim,
  runFire,
  fire,
  reload,
  butt,
  katana,
  dash,
  roll,
  hit,
  death,
}

/// The masterless samurai (Ronin) player component.
/// Uses independent movement + aim vectors (Project Zomboid aim-strafe style)
/// and the `characters/ronin_ghost_64px.png` sprite sheet.
class RoninPlayer extends SpriteAnimationComponent with HasGameReference {
  RoninPlayer({
    required super.position,
    required this.m4,
    required this.katana,
    required this.flowField,
    this.isBlockedAt,
    this.vfx,
    this.onDamaged,
    this.isRainEnabled,
  }) : super(
          size: Vector2.all(GameConfig.characterSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final M4Rifle m4;
  final Katana katana;
  final FlowField flowField;
  final bool Function(double x, double y)? isBlockedAt;
  final VfxSystem? vfx;
  final VoidCallback? onDamaged;
  final bool Function()? isRainEnabled;

  /// Stable torso target for camera follow (feet position + constant torso offset).
  final Vector2 cameraTarget = Vector2.zero();

  final Vector2 moveInput = Vector2.zero();
  final Vector2 aimInput = Vector2.zero();
  final Vector2 facing = Vector2(0, 1); // S
  final Vector2 aimDir = Vector2(0, 1); // Independent aim vector

  double health = GameConfig.playerMaxHealth;
  double maxHealth = GameConfig.playerMaxHealth;
  double speedMultiplier = 1.0;
  double _hitFlashTimer = 0;
  double _hurtAnimTimer = 0;

  // Dodge & Roll state
  DodgeState dodgeState = DodgeState.none;
  double _dodgeTimer = 0;
  double _dodgeSpeed = 0;
  double _dodgeCooldownTimer = 0;
  double _doubleTapTimer = 0;
  double _invincibilityTimer = 0;
  double _footstepTimer = 0;
  double _rollElapsed = 0;
  int _afterimageMask = 0;
  final Vector2 _dodgeDir = Vector2.zero();

  Map<RoninAnimState, SpriteAnimation>? _animBank;
  RoninAnimState _currentState = RoninAnimState.idle;
  bool _facingLeft = false;

  bool get isDodging => dodgeState != DodgeState.none;
  bool get isInvincible => _invincibilityTimer > 0;
  bool get canDodge => _dodgeCooldownTimer <= 0 && !katana.isSwinging;
  double get dodgeCooldownProgress =>
      (_dodgeCooldownTimer / GameConfig.dodgeCooldown).clamp(0.0, 1.0);

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xAAFF5252), BlendMode.srcATop);
  static final Paint _iframePaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0x8880CBC4), BlendMode.srcATop);
  static final Paint _shadowPaint = Paint()..color = const Color(0x77040D10);

  @override
  Future<void> onLoad() async {
    final rg = game as RoninGame;
    final sheet = await rg.images.load('characters/ronin_ghost_64px.png');
    final walkAnim = DirectionalSheet.loadRowFromImage(
      sheet,
      row: 1,
      frames: 8,
      fps: 10,
      loop: true,
    );
    final runAnim = DirectionalSheet.loadRowFromImage(
      sheet,
      row: 1,
      frames: 8,
      fps: 12,
      loop: true,
    );
    final shootAnim = DirectionalSheet.loadRowFromImage(
      sheet,
      row: 2,
      frames: 8,
      fps: 16,
      loop: true,
    );
    final buttAnim = DirectionalSheet.loadColsFromImage(
      sheet,
      row: 5,
      cols: const [0, 7],
      fps: 14,
      loop: false,
    );
    final katanaAnim = DirectionalSheet.loadColsFromImage(
      sheet,
      row: 4,
      cols: const [0, 1, 2, 7],
      fps: 18,
      loop: false,
    );
    final dashAnim = DirectionalSheet.loadColsFromImage(
      sheet,
      row: 5,
      cols: const [0, 6, 7],
      fps: 15,
      loop: false,
    );
    final rollAnim = DirectionalSheet.loadRowFromImage(
      sheet,
      row: 5,
      frames: 8,
      fps: 16,
      loop: false,
    );
    _animBank = {
      RoninAnimState.idle: DirectionalSheet.loadRowFromImage(
        sheet,
        row: 0,
        frames: 8,
        fps: 8,
        loop: true,
      ),
      RoninAnimState.walk: walkAnim,
      RoninAnimState.runAim: runAnim,
      RoninAnimState.runFire: shootAnim,
      RoninAnimState.fire: shootAnim,
      RoninAnimState.reload: DirectionalSheet.loadRowFromImage(
        sheet,
        row: 3,
        frames: 8,
        fps: 8.0 / GameConfig.m4ReloadDuration,
        loop: false,
      ),
      RoninAnimState.butt: buttAnim,
      RoninAnimState.katana: katanaAnim,
      RoninAnimState.dash: dashAnim,
      RoninAnimState.roll: rollAnim,
      RoninAnimState.hit: DirectionalSheet.loadColsFromImage(
        sheet,
        row: 6,
        cols: const [1, 2, 3, 4],
        fps: 16,
        loop: false,
      ),
      RoninAnimState.death: DirectionalSheet.loadRowFromImage(
        sheet,
        row: 7,
        frames: 8,
        fps: 10,
        loop: false,
      ),
    };
    animation = _animBank![RoninAnimState.idle];
    paint = _normalPaint;
  }

  void takeDamage(double dmg) {
    if (isInvincible || health <= 0) return;
    health = (health - dmg).clamp(0.0, maxHealth);
    _hitFlashTimer = 0.14;
    if (health > 0) {
      _hurtAnimTimer = 0.25;
    }
    vfx?.spawn(
      'combat/player_hit',
      position: Vector2(position.x, position.y - 6),
      displaySize: 28,
      priority: VfxPriority.playerDamage,
    );
    vfx?.triggerShake(2.0, 0.10);
    onDamaged?.call();
  }

  /// Handles a tap on the Dodge button:
  /// - Single tap: 1-tile sidestep (0.2s) in movement dir, or backward if idle.
  /// - Double tap within 250ms: upgrades to a 2-tile roll (0.5s) with 0.3s i-frames.
  /// - Cancels reload, but never interrupts a katana swing in progress.
  bool triggerDodgeTap() {
    if (katana.isSwinging || health <= 0) return false;

    if (_doubleTapTimer > 0 && dodgeState == DodgeState.sidestep) {
      _doubleTapTimer = 0;
      dodgeState = DodgeState.roll;
      _dodgeTimer = GameConfig.rollDuration;
      _rollElapsed = 0;
      _afterimageMask = 0;
      _dodgeSpeed =
          (GameConfig.rollDistanceTiles * GameConfig.tileSize) / GameConfig.rollDuration;
      _invincibilityTimer = GameConfig.rollInvincibilityDuration;
      _dodgeCooldownTimer = GameConfig.dodgeCooldown;
      m4.cancelReload();
      vfx?.spawn(
        'movement/dash_trail',
        position: position,
        displaySize: 36,
        angle: math.atan2(_dodgeDir.y, _dodgeDir.x),
        priority: VfxPriority.playerCombat,
        usePlayerTime: true,
      );
      vfx?.spawn(
        'movement/roll_dust',
        position: position,
        displaySize: 28,
        priority: VfxPriority.ambient,
        usePlayerTime: true,
      );
      vfx?.spawn(
        'movement/invulnerable_ring',
        position: Vector2(position.x, position.y - 4),
        displaySize: 32,
        priority: VfxPriority.playerCombat,
        usePlayerTime: true,
        durationSec: GameConfig.rollInvincibilityDuration,
      );
      return true;
    }

    if (_dodgeCooldownTimer > 0 || isDodging) return false;

    if (moveInput.length2 > 0) {
      _dodgeDir.setFrom(_snap8Way(moveInput));
    } else {
      _dodgeDir
        ..setFrom(aimDir)
        ..negate();
      if (_dodgeDir.length2 == 0) _dodgeDir.setValues(0, 1);
    }

    dodgeState = DodgeState.sidestep;
    _dodgeTimer = GameConfig.dodgeDuration;
    _dodgeSpeed =
        (GameConfig.dodgeDistanceTiles * GameConfig.tileSize) / GameConfig.dodgeDuration;
    _dodgeCooldownTimer = GameConfig.dodgeCooldown;
    _doubleTapTimer = GameConfig.dodgeDoubleTapWindow;
    m4.cancelReload();
    vfx?.spawn(
      'movement/sidestep_trail',
      position: position,
      displaySize: 28,
      angle: math.atan2(_dodgeDir.y, _dodgeDir.x),
      priority: VfxPriority.playerCombat,
      usePlayerTime: true,
    );
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (health <= 0) {
      _updateAnimationState(false);
      return;
    }

    if (_dodgeCooldownTimer > 0) {
      _dodgeCooldownTimer =
          (_dodgeCooldownTimer - dt).clamp(0.0, GameConfig.dodgeCooldown);
    }
    if (_doubleTapTimer > 0) {
      _doubleTapTimer = (_doubleTapTimer - dt).clamp(0.0, 1.0);
    }
    if (_invincibilityTimer > 0) {
      _invincibilityTimer = (_invincibilityTimer - dt).clamp(0.0, 1.0);
    }
    if (_hurtAnimTimer > 0) {
      _hurtAnimTimer = (_hurtAnimTimer - dt).clamp(0.0, 1.0);
    }

    if (_hitFlashTimer > 0) {
      _hitFlashTimer -= dt;
      paint = _hitFlashTimer > 0 ? _flashPaint : _normalPaint;
    } else if (isInvincible) {
      paint = _iframePaint;
    } else if (paint != _normalPaint) {
      paint = _normalPaint;
    }

    final bool isMoving = moveInput.length2 > 0 && !isDodging;

    if (isDodging) {
      final pDt = dt * speedMultiplier;
      _dodgeTimer -= pDt;
      _moveWithCollision(
        _dodgeDir.x * _dodgeSpeed * pDt,
        _dodgeDir.y * _dodgeSpeed * pDt,
      );

      if (dodgeState == DodgeState.roll) {
        _rollElapsed += pDt;
        final ms = _rollElapsed * 1000.0;
        final row = DirectionalSheet.directionRow(_dodgeDir);
        if (ms >= 0 && (_afterimageMask & 1) == 0) {
          _afterimageMask |= 1;
          vfx?.spawn(
            'movement/m4_afterimage',
            position: position,
            displaySize: GameConfig.characterSize,
            row: row,
            opacity: 0.55,
            priority: VfxPriority.playerCombat,
            usePlayerTime: true,
          );
        }
        if (ms >= 80 && (_afterimageMask & 2) == 0) {
          _afterimageMask |= 2;
          vfx?.spawn(
            'movement/m4_afterimage',
            position: position,
            displaySize: GameConfig.characterSize,
            row: row,
            opacity: 0.45,
            priority: VfxPriority.playerCombat,
            usePlayerTime: true,
          );
        }
        if (ms >= 160 && (_afterimageMask & 4) == 0) {
          _afterimageMask |= 4;
          vfx?.spawn(
            'movement/m4_afterimage',
            position: position,
            displaySize: GameConfig.characterSize,
            row: row,
            opacity: 0.35,
            priority: VfxPriority.playerCombat,
            usePlayerTime: true,
          );
        }
      }

      if (_dodgeTimer <= 0) {
        if (dodgeState == DodgeState.roll) {
          vfx?.spawn(
            'movement/roll_landing',
            position: position,
            displaySize: 24,
            priority: VfxPriority.ambient,
            usePlayerTime: true,
          );
        }
        dodgeState = DodgeState.none;
      }
    } else if (moveInput.length2 > 0) {
      final dir = _snap8Way(moveInput);
      facing.setFrom(dir);

      final speed = GameConfig.playerMoveSpeed *
          speedMultiplier *
          moveInput.length.clamp(0.0, 1.0);
      _moveWithCollision(dir.x * speed * dt, dir.y * speed * dt);

      _footstepTimer -= dt * speedMultiplier;
      if (_footstepTimer <= 0) {
        _footstepTimer = 0.14;
        final wet = isRainEnabled?.call() ?? false;
        vfx?.spawn(
          wet ? 'movement/wet_footstep' : 'movement/walk_footstep',
          position: position,
          displaySize: 18,
          priority: VfxPriority.ambient,
          usePlayerTime: true,
        );
      }
    }

    // Independent aim vector (Zomboid aim-strafe): aimInput overrides facing
    if (aimInput.length2 > 0.04) {
      aimDir
        ..setFrom(aimInput)
        ..normalize();
    } else if (moveInput.length2 > 0 && !m4.isFiring) {
      aimDir.setFrom(facing);
    }

    m4.updateWeapon(
      dt,
      origin: position,
      facing: aimDir,
      isMoving: isMoving,
      reloadSpeedMultiplier: speedMultiplier,
    );
    katana.updateWeapon(dt);

    _updateAnimationState(isMoving);
    cameraTarget.setValues(position.x, position.y + GameConfig.playerTorsoOffsetY);
    priority = position.y.toInt();
  }

  void _updateAnimationState(bool isMoving) {
    final bank = _animBank;
    if (bank == null) return;

    RoninAnimState nextState;
    if (health <= 0) {
      nextState = RoninAnimState.death;
    } else if (dodgeState == DodgeState.roll) {
      nextState = RoninAnimState.roll;
    } else if (dodgeState == DodgeState.sidestep) {
      nextState = RoninAnimState.dash;
    } else if (katana.isSwinging) {
      nextState = RoninAnimState.katana;
    } else if (m4.isMeleeing) {
      nextState = RoninAnimState.butt;
    } else if (m4.isReloading) {
      nextState = RoninAnimState.reload;
    } else if (m4.isFiring) {
      nextState = isMoving ? RoninAnimState.runFire : RoninAnimState.fire;
    } else if (_hurtAnimTimer > 0) {
      nextState = RoninAnimState.hit;
    } else if (isMoving) {
      nextState = aimInput.length2 > 0.04
          ? RoninAnimState.runAim
          : RoninAnimState.walk;
    } else {
      nextState = RoninAnimState.idle;
    }

    final dirVec = isDodging ? _dodgeDir : aimDir;
    if (dirVec.x < -0.01) {
      _facingLeft = true;
    } else if (dirVec.x > 0.01) {
      _facingLeft = false;
    }
    final desiredScaleX = _facingLeft ? -1.0 : 1.0;
    if (scale.x != desiredScaleX) {
      scale.x = desiredScaleX;
    }

    if (nextState != _currentState) {
      _currentState = nextState;
      animation = bank[nextState];
      if (nextState == RoninAnimState.reload ||
          nextState == RoninAnimState.butt ||
          nextState == RoninAnimState.katana ||
          nextState == RoninAnimState.dash ||
          nextState == RoninAnimState.roll ||
          nextState == RoninAnimState.hit ||
          nextState == RoninAnimState.death) {
        animationTicker?.reset();
      }
    }
  }

  void _moveWithCollision(double dx, double dy) {
    bool blocked(double x, double y) =>
        isBlockedAt != null ? isBlockedAt!(x, y) : flowField.isBlockedWorld(x, y);

    final nextX = position.x + dx;
    if (!blocked(nextX, position.y)) {
      position.x = nextX;
    }
    final nextY = position.y + dy;
    if (!blocked(position.x, nextY)) {
      position.y = nextY;
    }

    final half = GameConfig.characterSize * 0.4;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);
  }

  @override
  void render(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x * 0.5, size.y * 0.84),
        width: size.x * 0.56,
        height: size.y * 0.18,
      ),
      _shadowPaint,
    );
    super.render(canvas);
  }

  Vector2 _snap8Way(Vector2 v) {
    if (v.length2 == 0) return Vector2.zero();
    const step = math.pi / 4.0;
    final rad = math.atan2(v.y, v.x);
    final snappedRad = (rad / step).round() * step;
    return Vector2(math.cos(snappedRad), math.sin(snappedRad));
  }
}
