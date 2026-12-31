import 'dart:convert';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import '../config/game_config.dart';
import 'flow_field.dart';

class _GroundChunk {
  const _GroundChunk({
    required this.sprite,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final Sprite sprite;
  final double x;
  final double y;
  final double width;
  final double height;
}

class _GroundProp {
  const _GroundProp({
    required this.sprite,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final Sprite sprite;
  final double x;
  final double y;
  final double width;
  final double height;
}

/// A depth-sorted prop component interleaved with the player, zombies, and boss
/// by its foot Y coordinate.
class DepthPropComponent extends PositionComponent {
  DepthPropComponent({
    required this.sprite,
    required super.position,
    required super.size,
    required double anchorX,
    required double anchorY,
    required int depthY,
  }) : super(
          anchor: Anchor(anchorX, anchorY),
          priority: depthY,
        );

  final Sprite sprite;
  static final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  @override
  void render(Canvas canvas) {
    sprite.render(
      canvas,
      position: Vector2.zero(),
      size: size,
      overridePaint: _paint,
    );
  }
}

/// Moonlit Shrine world loaded from `assets/camera_world/world_map.json`
/// with off-screen-culled ground chunks, depth-sorted props, exact collision
/// rectangles, and playable bounds.
class ShrineWorld extends Component {
  ShrineWorld({required this.flowField});

  final FlowField flowField;

  final List<_GroundChunk> _chunks = <_GroundChunk>[];
  final List<_GroundProp> _groundProps = <_GroundProp>[];
  final List<DepthPropComponent> depthProps = <DepthPropComponent>[];
  final List<Rect> collisionRects = <Rect>[];
  final List<Vector2> lanternPositions = <Vector2>[];
  final List<Vector2> spawnCandidates = <Vector2>[];

  final Vector2 playerSpawn = Vector2(1280, 800);
  final Vector2 bossSpawn = Vector2(1280, 480);

  double playableLeft = 288;
  double playableTop = 128;
  double playableRight = 2272;
  double playableBottom = 1472;

  double camCenterX = 1280;
  double camCenterY = 800;
  double halfVpW = 160;
  double halfVpH = 90;

  static final Paint _chunkPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _fallbackPaint = Paint()..color = const Color(0xFF0E2329);

  @override
  Future<void> onLoad() async {
    final rawJson =
        await rootBundle.loadString('assets/camera_world/world_map.json');
    final mapData = jsonDecode(rawJson) as Map<String, dynamic>;

    // 1. Coarse row-major collision grid for FlowField & spawn filtering
    final collision = (mapData['collision'] as List<dynamic>).cast<int>();
    final cols = mapData['width'] as int;
    final rows = mapData['height'] as int;
    for (int ty = 0; ty < rows && ty < flowField.rows; ty++) {
      for (int tx = 0; tx < cols && tx < flowField.cols; tx++) {
        flowField.setBlockedTile(tx, ty, collision[ty * cols + tx] != 0);
      }
    }

    // 2. Playable bounds
    final ltrb = mapData['playableBoundsLTRB'] as List<dynamic>?;
    if (ltrb != null && ltrb.length >= 4) {
      playableLeft = (ltrb[0] as num).toDouble();
      playableTop = (ltrb[1] as num).toDouble();
      playableRight = (ltrb[2] as num).toDouble();
      playableBottom = (ltrb[3] as num).toDouble();
    }

    // 3. Exact collision rectangles
    final rects = mapData['collisionRects'] as List<dynamic>?;
    if (rects != null) {
      for (final r in rects) {
        final m = r as Map<String, dynamic>;
        final arr = m['rect'] as List<dynamic>;
        collisionRects.add(
          Rect.fromLTWH(
            (arr[0] as num).toDouble(),
            (arr[1] as num).toDouble(),
            (arr[2] as num).toDouble(),
            (arr[3] as num).toDouble(),
          ),
        );
      }
    }

    // 4. Spawns & lantern glow anchors
    final pSpawn = mapData['playerSpawn'] as List<dynamic>?;
    if (pSpawn != null && pSpawn.length >= 2) {
      playerSpawn.setValues(
        (pSpawn[0] as num).toDouble(),
        (pSpawn[1] as num).toDouble(),
      );
    }

    final bSpawn = mapData['bossSpawn'] as List<dynamic>?;
    if (bSpawn != null && bSpawn.length >= 2) {
      bossSpawn.setValues(
        (bSpawn[0] as num).toDouble(),
        (bSpawn[1] as num).toDouble(),
      );
    }

    final anchors = mapData['lanternGlowAnchors'] as List<dynamic>?;
    if (anchors != null) {
      for (final a in anchors) {
        final m = a as Map<String, dynamic>;
        lanternPositions.add(
          Vector2((m['x'] as num).toDouble(), (m['y'] as num).toDouble()),
        );
      }
    }

    final cands = mapData['spawnCandidates'] as List<dynamic>?;
    if (cands != null) {
      for (final c in cands) {
        final pair = c as List<dynamic>;
        spawnCandidates.add(
          Vector2((pair[0] as num).toDouble(), (pair[1] as num).toDouble()),
        );
      }
    }

    final g = findGame()!;

    // 5. Load opaque ground chunks
    final chunkList = mapData['groundChunks'] as List<dynamic>;
    for (final c in chunkList) {
      final m = c as Map<String, dynamic>;
      var path = m['path'] as String;
      if (path.startsWith('assets/')) {
        path = path.substring('assets/'.length);
      }
      final img = await g.images.load(path);
      _chunks.add(
        _GroundChunk(
          sprite: Sprite(img),
          x: (m['x'] as num).toDouble(),
          y: (m['y'] as num).toDouble(),
          width: (m['width'] as num).toDouble(),
          height: (m['height'] as num).toDouble(),
        ),
      );
    }

    // 6. Load prop sprites & place ground/depthSorted objects
    final propMeta = mapData['props'] as Map<String, dynamic>;
    final propSprites = <String, Sprite>{};
    for (final entry in propMeta.entries) {
      final m = entry.value as Map<String, dynamic>;
      var path = m['path'] as String;
      if (path.startsWith('assets/')) {
        path = path.substring('assets/'.length);
      }
      final img = await g.images.load(path);
      propSprites[entry.key] = Sprite(img);
    }

    final objects = mapData['objects'] as List<dynamic>;
    for (final o in objects) {
      final m = o as Map<String, dynamic>;
      final type = m['type'] as String;
      final sprite = propSprites[type];
      if (sprite == null) continue;

      final x = (m['x'] as num).toDouble();
      final y = (m['y'] as num).toDouble();
      final w = (m['width'] as num).toDouble();
      final h = (m['height'] as num).toDouble();
      final anchor = (m['anchor'] as List<dynamic>?) ?? const [0.5, 0.95];
      final ax = (anchor[0] as num).toDouble();
      final ay = (anchor[1] as num).toDouble();
      final layer = m['renderLayer'] as String? ?? 'depthSorted';
      final depthY = (m['depthY'] as num? ?? y).toInt();

      if (layer == 'ground') {
        _groundProps.add(
          _GroundProp(
            sprite: sprite,
            x: x - w * ax,
            y: y - h * ay,
            width: w,
            height: h,
          ),
        );
      } else {
        depthProps.add(
          DepthPropComponent(
            sprite: sprite,
            position: Vector2(x, y),
            size: Vector2(w, h),
            anchorX: ax,
            anchorY: ay,
            depthY: depthY,
          ),
        );
      }
    }
  }

  void updateCullingBounds(Vector2 camCenter, double vpWidth, double vpHeight) {
    camCenterX = camCenter.x;
    camCenterY = camCenter.y;
    halfVpW = vpWidth * 0.5 + 16.0;
    halfVpH = vpHeight * 0.5 + 16.0;
  }

  /// Resolves entity movement against playableBoundsLTRB and exact collisionRects.
  bool isBlockedForActor(double x, double y, {double radius = 8.0}) {
    if (x - radius < playableLeft ||
        x + radius > playableRight ||
        y - radius < playableTop ||
        y + radius > playableBottom) {
      return true;
    }
    for (int i = 0; i < collisionRects.length; i++) {
      final r = collisionRects[i];
      if (x + radius > r.left &&
          x - radius < r.right &&
          y + radius > r.top &&
          y - radius < r.bottom) {
        return true;
      }
    }
    return false;
  }

  @override
  void render(Canvas canvas) {
    if (_chunks.isEmpty) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
        _fallbackPaint,
      );
      return;
    }

    final viewLeft = camCenterX - halfVpW;
    final viewRight = camCenterX + halfVpW;
    final viewTop = camCenterY - halfVpH;
    final viewBottom = camCenterY + halfVpH;

    for (int i = 0; i < _chunks.length; i++) {
      final c = _chunks[i];
      if (c.x + c.width < viewLeft ||
          c.x > viewRight ||
          c.y + c.height < viewTop ||
          c.y > viewBottom) {
        continue;
      }
      c.sprite.render(
        canvas,
        position: Vector2(c.x, c.y),
        size: Vector2(c.width, c.height),
        overridePaint: _chunkPaint,
      );
    }

    for (int i = 0; i < _groundProps.length; i++) {
      final p = _groundProps[i];
      if (p.x + p.width < viewLeft ||
          p.x > viewRight ||
          p.y + p.height < viewTop ||
          p.y > viewBottom) {
        continue;
      }
      p.sprite.render(
        canvas,
        position: Vector2(p.x, p.y),
        size: Vector2(p.width, p.height),
        overridePaint: _chunkPaint,
      );
    }
  }
}
