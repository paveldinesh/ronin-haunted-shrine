import 'dart:convert';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import '../config/game_config.dart';
import 'flow_field.dart';

/// Painted moonlit Japanese night shrine courtyard loaded from
/// `assets/maps/isometric_shrine_map.json` and `isometric_shrine_stage.png`.
class ShrineWorld extends Component {
  ShrineWorld({required this.flowField});

  final FlowField flowField;

  Sprite? _stageSprite;
  final List<Vector2> lanternPositions = <Vector2>[];
  final Vector2 playerSpawn = Vector2(816, 560);
  final Vector2 bossSpawn = Vector2(880, 304);

  static final Paint _stagePaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _fallbackPaint = Paint()..color = const Color(0xFF0E2329);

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

    final img = await (findGame()!).images.load('maps/isometric_shrine_stage.png');
    _stageSprite = Sprite(img);
  }

  @override
  void render(Canvas canvas) {
    final sprite = _stageSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: Vector2.zero(),
        size: Vector2(GameConfig.worldWidth, GameConfig.worldHeight),
        overridePaint: _stagePaint,
      );
    } else {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, GameConfig.worldWidth, GameConfig.worldHeight),
        _fallbackPaint,
      );
    }
  }
}
