import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';

enum VfxPriority {
  ambient,
  pickups,
  enemyCombat,
  bossTelegraph,
  focus,
  playerCombat,
  playerDamage,
}

class VfxDef {
  VfxDef({
    required this.key,
    required this.path,
    required this.frameWidth,
    required this.frameHeight,
    required this.columns,
    required this.rows,
    required this.frameDurationSec,
    required this.loop,
    required this.anchorX,
    required this.anchorY,
    required this.additive,
    required this.maxActive,
    required this.worldTime,
  });

  final String key;
  final String path;
  final double frameWidth;
  final double frameHeight;
  final int columns;
  final int rows;
  final double frameDurationSec;
  final bool loop;
  final double anchorX;
  final double anchorY;
  final bool additive;
  final int maxActive;
  final bool worldTime;

  /// Pre-sliced sprites: `frames[row][col]`
  List<List<Sprite>>? frames;
}

class _VfxSlot {
  bool active = false;
  VfxDef? def;
  final Vector2 pos = Vector2.zero();
  double size = 32.0;
  double angle = 0.0;
  int row = 0;
  double elapsed = 0.0;
  double maxDuration = 0.0;
  double opacity = 1.0;
  VfxPriority priority = VfxPriority.ambient;
  bool usePlayerTime = false;
}

/// Pooled, off-screen-culled, priority-budgeted VFX system driven by
/// `assets/vfx_manifest.json` and `assets/vfx_event_rules.json`.
class VfxSystem extends Component {
  VfxSystem({this.maxSlots = 120})
      : _slots = List<_VfxSlot>.generate(maxSlots, (_) => _VfxSlot(), growable: false),
        super(priority: 850000);

  final int maxSlots;
  final List<_VfxSlot> _slots;
  final Map<String, VfxDef> _defs = <String, VfxDef>{};
  final math.Random _rng = math.Random();

  bool reduceFlashes = false;

  // Screen shake state (max 3.0 px)
  double _shakeAmp = 0.0;
  double _shakeTimer = 0.0;
  double _shakeDuration = 0.0;
  final Vector2 shakeOffset = Vector2.zero();

  // Camera view bounds for off-screen culling
  double _camX = 0;
  double _camY = 0;
  double _halfVpW = 240;
  double _halfVpH = 135;

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _addPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..blendMode = BlendMode.plus;

  Future<void> loadManifest(FlameGame game) async {
    final raw = await rootBundle.loadString('assets/vfx_manifest.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final effects = decoded['effects'] as Map<String, dynamic>;

    for (final entry in effects.entries) {
      final m = entry.value as Map<String, dynamic>;
      var path = m['path'] as String;
      if (path.startsWith('assets/')) {
        path = path.substring('assets/'.length);
      }
      final anchor = (m['anchor'] as List<dynamic>?) ?? const [0.5, 0.5];
      final layer = m['layer'] as String? ?? 'world';
      final def = VfxDef(
        key: entry.key,
        path: path,
        frameWidth: (m['frameWidth'] as num).toDouble(),
        frameHeight: (m['frameHeight'] as num).toDouble(),
        columns: (m['columns'] as num).toInt(),
        rows: (m['rows'] as num).toInt(),
        frameDurationSec: (m['frameDurationMs'] as num).toDouble() / 1000.0,
        loop: m['loop'] as bool? ?? false,
        anchorX: (anchor[0] as num).toDouble(),
        anchorY: (anchor[1] as num).toDouble(),
        additive: (m['blend'] as String? ?? 'normal') == 'add',
        maxActive: (m['maxActive'] as num? ?? 24).toInt(),
        worldTime: layer != 'hud',
      );
      _defs[entry.key] = def;

      // Pre-slice all world VFX atlases at startup to avoid runtime allocations
      if (layer != 'hud') {
        try {
          final img = await game.images.load(path);
          def.frames = List<List<Sprite>>.generate(def.rows, (r) {
            return List<Sprite>.generate(def.columns, (c) {
              return Sprite(
                img,
                srcPosition: Vector2(c * def.frameWidth, r * def.frameHeight),
                srcSize: Vector2(def.frameWidth, def.frameHeight),
              );
            }, growable: false);
          }, growable: false);
        } catch (_) {
          // Ignore missing optional assets in headless tests
        }
      }
    }

    // Register Bullet Time gold-white ring effect (8 frames of 256x256).
    try {
      final ringImg = await game.images.load('vfx/f06_bullet_time_ring_256px.png');
      final ringDef = VfxDef(
        key: 'focus/bullet_time_ring',
        path: 'vfx/f06_bullet_time_ring_256px.png',
        frameWidth: 256,
        frameHeight: 256,
        columns: 8,
        rows: 1,
        frameDurationSec: 0.055,
        loop: false,
        anchorX: 0.5,
        anchorY: 0.5,
        additive: true,
        maxActive: 2,
        worldTime: false,
      );
      ringDef.frames = [
        List<Sprite>.generate(
          8,
          (c) => Sprite(
            ringImg,
            srcPosition: Vector2(c * 256.0, 0),
            srcSize: Vector2.all(256),
          ),
          growable: false,
        ),
      ];
      _defs['focus/bullet_time_ring'] = ringDef;
    } catch (_) {}
  }

  void triggerShake(double pixels, double durationSec) {
    if (reduceFlashes) return;
    final clamped = pixels.clamp(0.0, 3.0);
    if (clamped >= _shakeAmp || _shakeTimer <= 0) {
      _shakeAmp = clamped;
      _shakeDuration = durationSec;
      _shakeTimer = durationSec;
    }
  }

  void spawn(
    String key, {
    required Vector2 position,
    double? displaySize,
    double angle = 0.0,
    int row = 0,
    double opacity = 1.0,
    VfxPriority priority = VfxPriority.playerCombat,
    bool usePlayerTime = false,
    double? durationSec,
  }) {
    final def = _defs[key];
    if (def == null || def.frames == null) return;

    // Enforce per-atlas maxActive budget
    int activeForKey = 0;
    int oldestForKey = -1;
    double oldestElapsed = -1;
    int freeIdx = -1;
    int lowestIdx = -1;
    int lowestPrio = 999;

    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];
      if (!s.active) {
        if (freeIdx == -1) freeIdx = i;
        continue;
      }
      if (identical(s.def, def)) {
        activeForKey++;
        if (s.elapsed > oldestElapsed) {
          oldestElapsed = s.elapsed;
          oldestForKey = i;
        }
      }
      if (s.priority.index < lowestPrio) {
        lowestPrio = s.priority.index;
        lowestIdx = i;
      }
    }

    int targetIdx;
    if (activeForKey >= def.maxActive && oldestForKey != -1) {
      targetIdx = oldestForKey;
    } else if (freeIdx != -1) {
      targetIdx = freeIdx;
    } else if (lowestIdx != -1 && lowestPrio <= priority.index) {
      targetIdx = lowestIdx;
    } else {
      return; // Pool saturated with higher-priority telegraphs
    }

    final slot = _slots[targetIdx];
    slot.active = true;
    slot.def = def;
    slot.pos.setFrom(position);
    slot.size = displaySize ?? (def.frameWidth * 0.5);
    slot.angle = angle;
    slot.row = row.clamp(0, def.rows - 1);
    slot.elapsed = 0.0;
    slot.maxDuration = durationSec ?? (def.loop ? 9999.0 : def.columns * def.frameDurationSec);
    slot.opacity = reduceFlashes ? (opacity * 0.45) : opacity;
    slot.priority = priority;
    slot.usePlayerTime = usePlayerTime;
  }

  void clearKey(String key) {
    final def = _defs[key];
    if (def == null) return;
    for (int i = 0; i < _slots.length; i++) {
      if (_slots[i].active && identical(_slots[i].def, def)) {
        _slots[i].active = false;
      }
    }
  }

  void clearAll() {
    for (int i = 0; i < _slots.length; i++) {
      _slots[i].active = false;
    }
    _shakeTimer = 0;
    shakeOffset.setZero();
  }

  void step(
    double realDt,
    double worldDt,
    double playerDt, {
    required Vector2 camCenter,
    required double vpWidth,
    required double vpHeight,
  }) {
    _camX = camCenter.x;
    _camY = camCenter.y;
    _halfVpW = vpWidth * 0.5;
    _halfVpH = vpHeight * 0.5;

    if (_shakeTimer > 0 && !reduceFlashes) {
      _shakeTimer -= realDt;
      if (_shakeTimer <= 0) {
        _shakeAmp = 0;
        shakeOffset.setZero();
      } else {
        final decay = (_shakeTimer / _shakeDuration).clamp(0.0, 1.0);
        final a = _shakeAmp * decay;
        shakeOffset.setValues(
          (_rng.nextDouble() * 2 - 1) * a,
          (_rng.nextDouble() * 2 - 1) * a,
        );
      }
    } else if (shakeOffset.length2 > 0) {
      shakeOffset.setZero();
    }

    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];
      if (!s.active) continue;
      final dt = s.usePlayerTime ? playerDt : worldDt;
      s.elapsed += dt;
      if (s.elapsed >= s.maxDuration) {
        s.active = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];
      if (!s.active) continue;
      final def = s.def!;
      final frames = def.frames;
      if (frames == null) continue;

      // Off-screen culling
      final margin = s.size;
      if ((s.pos.x - _camX).abs() > _halfVpW + margin ||
          (s.pos.y - _camY).abs() > _halfVpH + margin) {
        continue;
      }

      int col = (s.elapsed / def.frameDurationSec).floor();
      if (def.loop) {
        col %= def.columns;
      } else if (col >= def.columns) {
        col = def.columns - 1;
      }

      final sprite = frames[s.row][col];
      final paint = def.additive ? _addPaint : _normalPaint;
      paint.color = Color.fromRGBO(255, 255, 255, s.opacity.clamp(0.0, 1.0));

      canvas.save();
      canvas.translate(s.pos.x, s.pos.y);
      if (s.angle != 0) {
        canvas.rotate(s.angle);
      }
      sprite.render(
        canvas,
        position: Vector2(-s.size * def.anchorX, -s.size * def.anchorY),
        size: Vector2.all(s.size),
        overridePaint: paint,
      );
      canvas.restore();
    }
  }
}
