import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';
import '../../game/ronin_game.dart';
import '../../world/flow_field.dart';
import '../effects/vfx_system.dart';
import '../sprites/directional_sheet.dart';

enum BossPhase { phase1, phase2 }

enum BossAnimState { idle, walk, attack, hit, phaseShift, death }

/// Level 5 multi-phase Shrine Boss with full 8-direction animation states.
class ShrineBoss extends SpriteAnimationComponent with HasGameReference {
  ShrineBoss({required this.flowField})
      : super(
          size: Vector2.all(GameConfig.bossSize),
          anchor: const Anchor(0.5, 0.8125),
        );

  final FlowField flowField;

  bool active = false;
  double health = GameConfig.bossBaseHealth;
  double maxHealth = GameConfig.bossBaseHealth;
  BossPhase phase = BossPhase.phase1;

  double _attackCooldown = 0;
  double _attackAnimTimer = 0;
  double _phaseShiftTimer = 0;
  double _lungeCooldown = 3.5;
  double _lungeTimer = 0;
  double _summonCooldown = 6.0;
  double _hitFlashTimer = 0;

  final Vector2 _lungeDir = Vector2.zero();
  final Vector2 _moveDir = Vector2.zero();

  Map<BossAnimState, List<SpriteAnimation>>? _animBank;
  BossAnimState _state = BossAnimState.walk;
  int _dirRow = 0;

  static final Paint _phase1Paint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _phase2Paint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0x55D50000), BlendMode.srcATop);
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xCCFFFFFF), BlendMode.srcATop);
  static final Paint _auraPaint = Paint()
    ..color = const Color(0x44D50000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  VfxSystem? _vfx;

  @override
  Future<void> onLoad() async {
    final rg = game as RoninGame;
    _vfx = rg.vfxSystem;
    final manifest = rg.spriteManifest;
    _animBank = {
      BossAnimState.idle: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/idle',
      ),
      BossAnimState.walk: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/walk',
      ),
      BossAnimState.attack: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/attack',
      ),
      BossAnimState.hit: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/hit',
      ),
      BossAnimState.phaseShift: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/phase_shift',
      ),
      BossAnimState.death: await DirectionalSheet.loadFromManifest(
        rg,
        manifest,
        'boss/death',
      ),
    };
    animation = _animBank![BossAnimState.walk]![0];
    paint = _phase1Paint;
  }

  void spawn(Vector2 spawnPos) {
    position.setFrom(spawnPos);
    maxHealth = GameConfig.bossBaseHealth;
    health = maxHealth;
    phase = BossPhase.phase1;
    _attackCooldown = 0;
    _attackAnimTimer = 0;
    _phaseShiftTimer = 0;
    _lungeCooldown = 3.0;
    _lungeTimer = 0;
    _summonCooldown = 5.0;
    _hitFlashTimer = 0;
    active = true;
    priority = position.y.toInt();
  }

  void deactivate() {
    active = false;
  }

  bool takeDamage(double dmg) {
    if (!active) return false;
    health = (health - dmg).clamp(0.0, maxHealth);
    _hitFlashTimer = 0.08;
    if (health <= maxHealth * 0.5 && phase == BossPhase.phase1) {
      phase = BossPhase.phase2;
      _phaseShiftTimer = 0.8;
      _vfx?.spawn(
        'boss/boss_phase_shift',
        position: position,
        displaySize: 80,
        priority: VfxPriority.bossTelegraph,
      );
      _vfx?.triggerShake(2.5, 0.14);
    }
    if (health <= 0) {
      active = false;
      _vfx?.spawn(
        'boss/boss_death',
        position: position,
        displaySize: 88,
        priority: VfxPriority.bossTelegraph,
      );
      return true;
    }
    return false;
  }

  void stepBoss(
    double worldDt, {
    required Vector2 playerPos,
    required void Function(double dmg) onAttackPlayer,
    required void Function(Vector2 nearPos) onSummonMinions,
  }) {
    if (!active) return;

    if (_attackCooldown > 0) _attackCooldown -= worldDt;
    if (_attackAnimTimer > 0) _attackAnimTimer -= worldDt;
    if (_phaseShiftTimer > 0) _phaseShiftTimer -= worldDt;
    if (_hitFlashTimer > 0) {
      _hitFlashTimer -= worldDt;
      paint = _hitFlashTimer > 0
          ? _flashPaint
          : (phase == BossPhase.phase2 ? _phase2Paint : _phase1Paint);
    } else {
      paint = phase == BossPhase.phase2 ? _phase2Paint : _phase1Paint;
    }

    final isPhase2 = phase == BossPhase.phase2;
    final baseSpeed = isPhase2 ? 68.0 : 48.0;

    if (isPhase2) {
      _lungeCooldown -= worldDt;
      if (_lungeCooldown <= 0 && _lungeTimer <= 0) {
        _lungeCooldown = 4.0;
        _lungeTimer = 0.35;
        _attackAnimTimer = 0.5;
        _vfx?.spawn(
          'boss/boss_warning',
          position: position,
          displaySize: 64,
          priority: VfxPriority.bossTelegraph,
          durationSec: 0.45,
        );
        _lungeDir
          ..setFrom(playerPos)
          ..sub(position);
        if (_lungeDir.length2 > 0) _lungeDir.normalize();
      }

      _summonCooldown -= worldDt;
      if (_summonCooldown <= 0) {
        _summonCooldown = 7.5;
        onSummonMinions(position);
      }
    }

    if (_lungeTimer > 0) {
      _lungeTimer -= worldDt;
      _moveWithCollision(_lungeDir.x * 220.0 * worldDt, _lungeDir.y * 220.0 * worldDt);
    } else {
      flowField.sampleDirection(position, _moveDir);
      if (_moveDir.length2 == 0) {
        _moveDir
          ..setFrom(playerPos)
          ..sub(position);
        if (_moveDir.length2 > 0) _moveDir.normalize();
      }
      _moveWithCollision(_moveDir.x * baseSpeed * worldDt, _moveDir.y * baseSpeed * worldDt);
    }

    priority = position.y.toInt();

    final dxP = playerPos.x - position.x;
    final dyP = playerPos.y - position.y;
    const hitRange = 28.0;
    if (dxP * dxP + dyP * dyP <= hitRange * hitRange && _attackCooldown <= 0) {
      _attackCooldown = isPhase2 ? 0.75 : 1.05;
      _attackAnimTimer = 0.5;
      _vfx?.spawn(
        'boss/boss_slam',
        position: position,
        displaySize: 72,
        priority: VfxPriority.bossTelegraph,
      );
      _vfx?.triggerShake(2.0, 0.10);
      onAttackPlayer(isPhase2 ? 22.0 : 16.0);
    }

    final row = _moveDir.length2 > 0
        ? DirectionalSheet.directionRow(_moveDir)
        : _dirRow;
    final nextState = _phaseShiftTimer > 0
        ? BossAnimState.phaseShift
        : (_attackAnimTimer > 0 ? BossAnimState.attack : BossAnimState.walk);
    _setAnim(nextState, row);
  }

  void _setAnim(BossAnimState nextState, int row) {
    final bank = _animBank;
    if (bank == null) return;
    if (nextState != _state || row != _dirRow) {
      _state = nextState;
      _dirRow = row;
      animation = bank[nextState]![row];
      if (nextState == BossAnimState.attack ||
          nextState == BossAnimState.phaseShift) {
        animationTicker?.reset();
      }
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
    final half = size.x * 0.35;
    position.x = position.x.clamp(half, GameConfig.worldWidth - half);
    position.y = position.y.clamp(half, GameConfig.worldHeight - half);
  }

  static final Paint _shadowPaint = Paint()..color = const Color(0x77040D10);

  @override
  void render(Canvas canvas) {
    if (!active) return;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x * 0.5, size.y * 0.84),
        width: size.x * 0.62,
        height: size.y * 0.18,
      ),
      _shadowPaint,
    );
    canvas.drawCircle(Offset(size.x * 0.5, size.y * 0.75), 24, _auraPaint);
    super.render(canvas);
  }
}
