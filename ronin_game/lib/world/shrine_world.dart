import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import '../config/game_config.dart';
import 'flow_field.dart';

class _WorldProp {
  const _WorldProp({
    required this.sprite,
    required this.pos,
    required this.size,
  });

  final Sprite sprite;
  final Vector2 pos;
  final Vector2 size;
}

/// Painted moonlit Japanese night shrine courtyard loaded from
/// `assets/maps/isometric_shrine_map.json` with finer-scaled ground texture,
/// discoverable shrine landmarks, sparse moss/grass/fallen leaves, and moonlit horizon.
class ShrineWorld extends Component {
  ShrineWorld({required this.flowField});

  final FlowField flowField;

  Sprite? _stageSprite;
  final List<Vector2> lanternPositions = <Vector2>[];
  final Vector2 playerSpawn = Vector2(816, 560);
  final Vector2 bossSpawn = Vector2(880, 304);

  final List<_WorldProp> _props = <_WorldProp>[];
  final List<Offset> _leaves = <Offset>[];

  static final Paint _stagePaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _fallbackPaint = Paint()..color = const Color(0xFF0E2329);
  static final Paint _nightTintPaint = Paint()..color = const Color(0x22071B22);
  static final Paint _mountainPaint = Paint()..color = const Color(0xAA0A1D24);
  static final Paint _mountainFarPaint = Paint()..color = const Color(0x6612313B);
  static final Paint _moonPaint = Paint()..color = const Color(0x30E0F2F1);
  static final Paint _leafPaint = Paint()..color = const Color(0xAAAD4E3A);
  static final Paint _shadowPaint = Paint()..color = const Color(0x55040D10);

  @override
  Future<void> onLoad() async {
    final rawJson = await rootBundle.loadString('assets/maps/isometric_shrine_map.json');
    final mapData = jsonDecode(rawJson) as Map<String, dynamic>;

    final collision = (mapData['collision'] as List<dynamic>).cast<int>();
    final cols = mapData['width'] as int;
    final rows = mapData['height'] as int;
    for (int ty = 0; ty < rows && ty < flowField.rows; ty++) {
      for (int tx = 0; tx < cols && tx < flowField.cols; tx++) {
        final blocked = collision[ty * cols + tx] != 0;
        flowField.setBlockedTile(tx, ty, blocked);
      }
    }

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
        final pair = a as List<dynamic>;
        lanternPositions.add(
          Vector2((pair[0] as num).toDouble(), (pair[1] as num).toDouble()),
        );
      }
    }

    final g = findGame()!;
    _stageSprite = Sprite(await g.images.load('maps/isometric_shrine_stage.png'));

    // Load sparse environmental props (placed around perimeter & shrine landmarks)
    final torii = Sprite(await g.images.load('props/torii.png'));
    final shrine = Sprite(await g.images.load('props/shrine.png'));
    final stoneLantern = Sprite(await g.images.load('props/stone_lantern.png'));
    final paperLantern = Sprite(await g.images.load('props/paper_lantern.png'));
    final jizo = Sprite(await g.images.load('props/jizo_statue.png'));
    final mossRock = Sprite(await g.images.load('props/moss_rock.png'));
    final pine = Sprite(await g.images.load('props/pine.png'));

    _props.addAll([
      _WorldProp(sprite: shrine, pos: Vector2(880, 175), size: Vector2(64, 64)),
      _WorldProp(sprite: torii, pos: Vector2(880, 260), size: Vector2(54, 54)),
      _WorldProp(sprite: torii, pos: Vector2(360, 470), size: Vector2(48, 48)),
      _WorldProp(sprite: torii, pos: Vector2(1340, 470), size: Vector2(48, 48)),
      _WorldProp(sprite: jizo, pos: Vector2(730, 230), size: Vector2(28, 28)),
      _WorldProp(sprite: jizo, pos: Vector2(1030, 230), size: Vector2(28, 28)),
      _WorldProp(sprite: jizo, pos: Vector2(520, 740), size: Vector2(28, 28)),
      _WorldProp(sprite: jizo, pos: Vector2(1180, 740), size: Vector2(28, 28)),
      _WorldProp(sprite: stoneLantern, pos: Vector2(660, 320), size: Vector2(24, 24)),
      _WorldProp(sprite: stoneLantern, pos: Vector2(1100, 320), size: Vector2(24, 24)),
      _WorldProp(sprite: stoneLantern, pos: Vector2(640, 680), size: Vector2(24, 24)),
      _WorldProp(sprite: stoneLantern, pos: Vector2(1120, 680), size: Vector2(24, 24)),
      _WorldProp(sprite: paperLantern, pos: Vector2(460, 270), size: Vector2(18, 18)),
      _WorldProp(sprite: paperLantern, pos: Vector2(1240, 270), size: Vector2(18, 18)),
      _WorldProp(sprite: mossRock, pos: Vector2(260, 360), size: Vector2(26, 26)),
      _WorldProp(sprite: mossRock, pos: Vector2(1420, 620), size: Vector2(26, 26)),
      _WorldProp(sprite: pine, pos: Vector2(180, 200), size: Vector2(56, 56)),
      _WorldProp(sprite: pine, pos: Vector2(1480, 210), size: Vector2(56, 56)),
      _WorldProp(sprite: pine, pos: Vector2(200, 780), size: Vector2(56, 56)),
      _WorldProp(sprite: pine, pos: Vector2(1460, 790), size: Vector2(56, 56)),
    ]);

    // Register lantern glow positions for placed lanterns
    lanternPositions.addAll([
      Vector2(660, 314),
      Vector2(1100, 314),
      Vector2(640, 674),
      Vector2(1120, 674),
      Vector2(460, 266),
      Vector2(1240, 266),
    ]);

    // Sparse fallen leaves scattered across the courtyard
    final rng = math.Random(17);
    for (int i = 0; i < 65; i++) {
      _leaves.add(
        Offset(
          120 + rng.nextDouble() * (GameConfig.worldWidth - 240),
          120 + rng.nextDouble() * (GameConfig.worldHeight - 240),
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    final sprite = _stageSprite;
    if (sprite != null) {
      // Tile stage at 0.5x scale (836x470.5) to reduce ground texture scale
      // while preserving the full 1672x941 explorable combat area.
      const halfW = GameConfig.worldWidth * 0.5;
      const halfH = GameConfig.worldHeight * 0.5;
      final tileSize = Vector2(halfW, halfH);
      for (int y = 0; y < 2; y++) {
        for (int x = 0; x < 2; x++) {
          sprite.render(
            canvas,
            position: Vector2(x * halfW, y * halfH),
            size: tileSize,
            overridePaint: _stagePaint,
          );
        }
      }
    } else {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
        _fallbackPaint,
      );
    }

    // Subtle teal-blue night atmospheric tint
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
      _nightTintPaint,
    );

    // Moonlit mountain silhouette along the northern edge
    canvas.drawCircle(const Offset(1280, 54), 38, _moonPaint);
    canvas.drawRect(const Rect.fromLTWH(0, 0, GameConfig.worldWidth, 34), _mountainFarPaint);
    canvas.drawRect(const Rect.fromLTWH(0, 0, GameConfig.worldWidth, 18), _mountainPaint);

    // Sparse fallen leaves
    for (int i = 0; i < _leaves.length; i++) {
      final l = _leaves[i];
      canvas.drawRect(Rect.fromLTWH(l.dx, l.dy, 2.5, 1.5), _leafPaint);
    }

    // Shrine landmarks & perimeter props with contact shadows
    for (int i = 0; i < _props.length; i++) {
      final p = _props[i];
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(p.pos.x, p.pos.y + p.size.y * 0.38),
          width: p.size.x * 0.72,
          height: p.size.y * 0.22,
        ),
        _shadowPaint,
      );
      p.sprite.render(
        canvas,
        position: Vector2(p.pos.x - p.size.x * 0.5, p.pos.y - p.size.y * 0.5),
        size: p.size,
        overridePaint: _stagePaint,
      );
    }
  }
}
