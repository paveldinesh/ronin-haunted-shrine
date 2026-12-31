import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../world/flow_field.dart';
import '../sprites/directional_sheet.dart';
import '../weapons/katana.dart';
import '../weapons/m4_rifle.dart';

enum DodgeState { none, sidestep, roll }

enum RoninAnimState { idle, walk, fire, reload, butt, katana, sidestep, roll }

/// The masterless samurai (Ronin) player component.
/// Uses independent movement + aim vectors (Project Zomboid aim-strafe style)
/// and 8-direction sprite sheets from `assets/sprites/ronin/`.
class RoninPlayer extends SpriteAnimationComponent with HasGameReference {
  RoninPlayer({
    required super.position,
    required this.m4,
    required this.katana,
    required this.flowField,
  }) : super(
          size: Vector2.all(GameConfig.characterSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final M4Rifle m4;
  final Katana katana;
  final FlowField flowField;

  final Vector2 moveInput = Vector2.zero();
  final Vector2 aimInput = Vector2.zero();
  final Vector2 facing = Vector2(0, 1); // S
  final Vector2 aimDir = Vector2(0, 1); // Independent aim vector

  double health = GameConfig.playerMaxHealth;
  double maxHealth = GameConfig.playerMaxHealth;
  double speedMultiplier = 1.0;
  double _hitFlashTimer = 0;

  // Dodge & Roll state
  DodgeState dodgeState = DodgeState.none;
  double _dodgeTimer = 0;
  double _dodgeSpeed = 0;
  double _dodgeCooldownTimer = 0;
  double _doubleTapTimer = 0;
  double _invincibilityTimer = 0;
  final Vector2 _dodgeDir = Vector2.zero();

  // 8-direction animation bank: [state] -> list of 8 directional animations
  Map<RoninAnimState, List<SpriteAnimation>>? _animBank;
  RoninAnimState _currentState = RoninAnimState.idle;
  int _currentDirRow = 0;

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

  @override
  Future<void> onLoad() async {
    final fg = game;
    _animBank = {
      RoninAnimState.idle: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/m4_idle.png',
        columns: 4,
        frameSize: 64,
        stepTime: 0.18,
      ),
      RoninAnimState.walk: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/m4_walk.png',
        columns: 8,
        frameSize: 64,
        stepTime: 0.095,
      ),
      RoninAnimState.fire: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/fire.png',
        columns: 4,
        frameSize: 64,
        stepTime: 0.075,
      ),
      RoninAnimState.reload: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/reload.png',
        columns: 12,
        frameSize: 64,
        stepTime: 0.125,
        loop: false,
      ),
      RoninAnimState.butt: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/butt.png',
        columns: 6,
        frameSize: 64,
        stepTime: 0.065,
        loop: false,
      ),
      RoninAnimState.katana: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/katana_swing.png',
        columns: 8,
        frameSize: 64,
        stepTime: 0.075,
        loop: false,
      ),
      RoninAnimState.sidestep: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/sidestep.png',
        columns: 4,
        frameSize: 64,
        stepTime: 0.05,
        loop: false,
      ),
      RoninAnimState.roll: await DirectionalSheet.load8Dir(
        fg,
        'sprites/ronin/roll.png',
        columns: 8,
        frameSize: 64,
        stepTime: 0.0625,
        loop: false,
      ),
    };
    animation = _animBank![RoninAnimState.idle]![0];
    paint = _normalPaint;
  }

  void takeDamage(double dmg) {
    if (isInvincible) return;
    health = (health - dmg).clamp(0.0, maxHealth);
    _hitFlashTimer = 0.12;
  }

  /// Handles a tap on the Dodge button:
  /// - Single tap: 1-tile sidestep (0.2s) in movement dir, or backward if idle.
  /// - Double tap within 250ms: upgrades to a 2-tile roll (0.5s) with 0.3s i-frames.
  /// - Cancels reload, but never interrupts a katana swing in progress.
  bool triggerDodgeTap() {
    if (katana.isSwinging) return false;

    if (_doubleTapTimer > 0 && dodgeState == DodgeState.sidestep) {
      _doubleTapTimer = 0;
      dodgeState = DodgeState.roll;
      _dodgeTimer = GameConfig.rollDuration;
      _dodgeSpeed =
          (GameConfig.rollDistanceTiles * GameConfig.tileSize) / GameConfig.rollDuration;
      _invincibilityTimer = GameConfig.rollInvincibilityDuration;
      _dodgeCooldownTimer = GameConfig.dodgeCooldown;
      m4.cancelReload();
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
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);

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

      if (_dodgeTimer <= 0) {
        dodgeState = DodgeState.none;
      }
    } else if (moveInput.length2 > 0) {
      final dir = _snap8Way(moveInput);
      facing.setFrom(dir);

      final speed = GameConfig.playerMoveSpeed *
          speedMultiplier *
          moveInput.length.clamp(0.0, 1.0);
      _moveWithCollision(dir.x * speed * dt, dir.y * speed * dt);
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
    priority = position.y.toInt();
  }

  void _updateAnimationState(bool isMoving) {
    final bank = _animBank;
    if (bank == null) return;

    RoninAnimState nextState;
    if (dodgeState == DodgeState.roll) {
      nextState = RoninAnimState.roll;
    } else if (dodgeState == DodgeState.sidestep) {
      nextState = RoninAnimState.sidestep;
    } else if (katana.isSwinging) {
      nextState = RoninAnimState.katana;
    } else if (m4.isMeleeing) {
      nextState = RoninAnimState.butt;
    } else if (m4.isReloading) {
      nextState = RoninAnimState.reload;
    } else if (m4.isFiring) {
      nextState = RoninAnimState.fire;
    } else if (isMoving) {
      nextState = RoninAnimState.walk;
    } else {
      nextState = RoninAnimState.idle;
    }

    final dirVec = isDodging ? _dodgeDir : aimDir;
    final dirRow = DirectionalSheet.directionRow(dirVec);

    if (nextState != _currentState || dirRow != _currentDirRow) {
      _currentState = nextState;
      _currentDirRow = dirRow;
      animation = bank[nextState]![dirRow];
      animationTicker?.reset();
    }
  }

  void _moveWithCollision(double dx, double dy) {
    final nextX = position.x + dx;
    if (!flowField.isBlockedWorld(nextX, position.y)) {
      position.x = nextX;
    }
    final nextY = position.y + dy;
    if (!flowField.isBlockedWorld(position.x, nextY)) {
      position.y = nextY;
    }

    final half = GameConfig.characterSize * 0.4;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);
  }

  static final Paint _shadowPaint = Paint()..color = const Color(0x77040D10);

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
