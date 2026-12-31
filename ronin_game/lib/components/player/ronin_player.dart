import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../world/flow_field.dart';
import '../weapons/katana.dart';
import '../weapons/m4_rifle.dart';

enum DodgeState { none, sidestep, roll }

enum RoninAnimState { idle, walk, run, jump, dash }

/// The masterless samurai (Ronin) player component.
/// Supports 8-direction movement, sidestep dodge, double-tap roll with i-frames,
/// reload-cancel rules, and 5-row sprite-sheet animations (with static fallback).
class RoninPlayer extends SpriteAnimationGroupComponent<RoninAnimState>
    with HasGameReference {
  RoninPlayer({
    required super.position,
    required this.m4,
    required this.katana,
    required this.flowField,
  }) : super(
          size: Vector2.all(GameConfig.characterSize),
          anchor: Anchor.center,
          current: RoninAnimState.idle,
        );

  final M4Rifle m4;
  final Katana katana;
  final FlowField flowField;

  final Vector2 moveInput = Vector2.zero();
  final Vector2 facing = Vector2(1, 0);

  double health = GameConfig.playerMaxHealth;
  double maxHealth = GameConfig.playerMaxHealth;
  double speedMultiplier = 1.0;
  double _hitFlashTimer = 0;

  // Dodge & Roll state
  DodgeState dodgeState = DodgeState.none;
  double _dodgeTimer = 0;
  double _dodgeDuration = 0;
  double _dodgeSpeed = 0;
  double _dodgeCooldownTimer = 0;
  double _doubleTapTimer = 0;
  double _invincibilityTimer = 0;
  final Vector2 _dodgeDir = Vector2.zero();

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
    try {
      final sheet = await game.images.load('player_ronin.png');
      final cell = Vector2(192, 192);
      animations = {
        RoninAnimState.idle: SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: 5,
            stepTime: 0.12,
            textureSize: cell,
            texturePosition: Vector2(0, 0),
          ),
        ),
        RoninAnimState.walk: SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: 5,
            stepTime: 0.10,
            textureSize: cell,
            texturePosition: Vector2(0, 192),
          ),
        ),
        RoninAnimState.run: SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: 5,
            stepTime: 0.08,
            textureSize: cell,
            texturePosition: Vector2(0, 384),
          ),
        ),
        RoninAnimState.jump: SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: 5,
            stepTime: 0.10,
            textureSize: cell,
            texturePosition: Vector2(0, 576),
          ),
        ),
        RoninAnimState.dash: SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: 5,
            stepTime: 0.06,
            textureSize: cell,
            texturePosition: Vector2(0, 768),
          ),
        ),
      };
    } catch (_) {
      final fallback = await game.loadSprite('ronin_64px.png');
      final staticAnim = SpriteAnimation.spriteList([fallback], stepTime: 1.0);
      animations = {
        RoninAnimState.idle: staticAnim,
        RoninAnimState.walk: staticAnim,
        RoninAnimState.run: staticAnim,
        RoninAnimState.jump: staticAnim,
        RoninAnimState.dash: staticAnim,
      };
    }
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

    // Double-tap upgrade into Roll
    if (_doubleTapTimer > 0 && dodgeState == DodgeState.sidestep) {
      _doubleTapTimer = 0;
      dodgeState = DodgeState.roll;
      _dodgeDuration = GameConfig.rollDuration;
      _dodgeTimer = GameConfig.rollDuration;
      _dodgeSpeed =
          (GameConfig.rollDistanceTiles * GameConfig.tileSize) / GameConfig.rollDuration;
      _invincibilityTimer = GameConfig.rollInvincibilityDuration;
      _dodgeCooldownTimer = GameConfig.dodgeCooldown;
      m4.cancelReload();
      return true;
    }

    if (_dodgeCooldownTimer > 0 || isDodging) return false;

    // Determine direction: movement direction if moving, otherwise backward
    if (moveInput.length2 > 0) {
      _dodgeDir.setFrom(_snap8Way(moveInput));
    } else {
      _dodgeDir
        ..setFrom(facing)
        ..negate();
      if (_dodgeDir.length2 == 0) _dodgeDir.setValues(-1, 0);
    }

    dodgeState = DodgeState.sidestep;
    _dodgeDuration = GameConfig.dodgeDuration;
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

    if (isDodging) {
      if (animations != null) {
        current = dodgeState == DodgeState.roll
            ? RoninAnimState.jump
            : RoninAnimState.dash;
      }
      final pDt = dt * speedMultiplier;
      _dodgeTimer -= pDt;
      _moveWithCollision(
        _dodgeDir.x * _dodgeSpeed * pDt,
        _dodgeDir.y * _dodgeSpeed * pDt,
      );

      if (dodgeState == DodgeState.roll) {
        final progress = 1.0 - (_dodgeTimer / _dodgeDuration).clamp(0.0, 1.0);
        angle = (scale.x >= 0 ? 1 : -1) * progress * 6.283185307179586;
      }

      if (_dodgeTimer <= 0) {
        dodgeState = DodgeState.none;
        angle = 0;
      }
    } else if (moveInput.length2 > 0) {
      if (animations != null) {
        current = moveInput.length > 0.65
            ? RoninAnimState.run
            : RoninAnimState.walk;
      }
      // Movement stays enabled during reload
      final dir = _snap8Way(moveInput);
      facing.setFrom(dir);

      if (dir.x < -0.1 && scale.x > 0) {
        scale.x = -1;
      } else if (dir.x > 0.1 && scale.x < 0) {
        scale.x = 1;
      }

      final speed = GameConfig.playerMoveSpeed *
          speedMultiplier *
          moveInput.length.clamp(0.0, 1.0);
      _moveWithCollision(dir.x * speed * dt, dir.y * speed * dt);
    } else {
      if (animations != null) {
        current = RoninAnimState.idle;
      }
    }

    // Shooting & katana timing stay normal; reload uses speedMultiplier
    m4.updateWeapon(
      dt,
      origin: position,
      facing: facing,
      reloadSpeedMultiplier: speedMultiplier,
    );
    katana.updateWeapon(dt);

    // Depth sort priority based on Y position
    priority = position.y.toInt();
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

    final half = GameConfig.characterSize * 0.35;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);
  }

  Vector2 _snap8Way(Vector2 v) {
    if (v.length2 == 0) return Vector2.zero();
    const step = 3.141592653589793 / 4.0;
    final rad = _atan2(v.y, v.x);
    final snappedRad = (rad / step).round() * step;
    return Vector2(_cos(snappedRad), _sin(snappedRad));
  }

  double _atan2(double y, double x) =>
      Vector2(x, y).screenAngle() - 1.5707963267948966;

  double _cos(double rad) {
    final v = Vector2(1, 0)..rotate(rad);
    return v.x;
  }

  double _sin(double rad) {
    final v = Vector2(1, 0)..rotate(rad);
    return v.y;
  }
}
