import 'dart:ui';

import 'package:flame/components.dart';
import '../config/game_config.dart';
import 'flow_field.dart';

/// Haunted Japanese night shrine arena (3/4 top-down pixel grid).
/// Teal-blue night palette, stone paths & steps, torii gate, stone & paper
/// lanterns, moss-covered statues, misty mountains, and large moon (no water).
class ShrineWorld extends Component {
  ShrineWorld({required this.flowField});

  final FlowField flowField;

  late final Paint _grassDarkPaint;
  late final Paint _grassMidPaint;
  late final Paint _stoneBasePaint;
  late final Paint _stoneEdgePaint;
  late final Paint _stepLightPaint;
  late final Paint _pillarBasePaint;
  late final Paint _pillarTopPaint;
  late final Paint _mossPaint;
  late final Paint _toriiRedPaint;
  late final Paint _toriiDarkRedPaint;
  late final Paint _lanternBodyPaint;
  late final Paint _mistPaint;
  late final Paint _moonPaint;
  late final Paint _borderPaint;

  final List<(int, int)> _obstacles = <(int, int)>[];
  final List<Vector2> lanternPositions = <Vector2>[];

  @override
  Future<void> onLoad() async {
    _grassDarkPaint = Paint()..color = const Color(0xFF0E2329);
    _grassMidPaint = Paint()..color = const Color(0xFF143138);
    _stoneBasePaint = Paint()..color = const Color(0xFF283A40);
    _stoneEdgePaint = Paint()..color = const Color(0xFF1C2B30);
    _stepLightPaint = Paint()..color = const Color(0xFF395057);
    _pillarBasePaint = Paint()..color = const Color(0xFF37474F);
    _pillarTopPaint = Paint()..color = const Color(0xFF546E7A);
    _mossPaint = Paint()..color = const Color(0xFF2E7D32);
    _toriiRedPaint = Paint()..color = const Color(0xFFB71C1C);
    _toriiDarkRedPaint = Paint()..color = const Color(0xFF7F0000);
    _lanternBodyPaint = Paint()..color = const Color(0xFFFFB74D);
    _mistPaint = Paint()..color = const Color(0x1880CBC4);
    _moonPaint = Paint()..color = const Color(0x28E0F2F1);
    _borderPaint = Paint()
      ..color = const Color(0xFF3A5A60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    _initObstaclesAndLanterns();
  }

  void _initObstaclesAndLanterns() {
    final midX = GameConfig.worldTilesX ~/ 2;
    final midY = GameConfig.worldTilesY ~/ 2;
    final ts = GameConfig.tileSize;

    // Symmetrical moss-covered stone statues & lantern pillars
    final coords = <(int, int)>[
      (midX - 5, midY - 5),
      (midX + 4, midY - 5),
      (midX - 5, midY + 4),
      (midX + 4, midY + 4),
      (midX - 10, midY - 3),
      (midX - 10, midY + 2),
      (midX + 9, midY - 3),
      (midX + 9, midY + 2),
      (midX - 3, midY - 10),
      (midX + 2, midY - 10),
      (midX - 3, midY + 9),
      (midX + 2, midY + 9),
    ];

    for (final (tx, ty) in coords) {
      flowField.setBlockedTile(tx, ty, true);
      _obstacles.add((tx, ty));
      lanternPositions.add(Vector2(tx * ts + ts * 0.5, ty * ts + ts * 0.35));
    }

    // Torii gate posts (north entrance of central shrine)
    flowField.setBlockedTile(midX - 3, midY - 6, true);
    flowField.setBlockedTile(midX + 2, midY - 6, true);
    lanternPositions.add(Vector2((midX - 2) * ts, (midY - 6) * ts + 8));
    lanternPositions.add(Vector2((midX + 2) * ts, (midY - 6) * ts + 8));
  }

  @override
  void render(Canvas canvas) {
    final w = GameConfig.worldWidth;
    final h = GameConfig.worldHeight;
    final ts = GameConfig.tileSize;

    // Base night ground
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), _grassDarkPaint);

    // Subtle checkerboard moss/grass patches
    for (int ty = 0; ty < GameConfig.worldTilesY; ty++) {
      for (int tx = 0; tx < GameConfig.worldTilesX; tx++) {
        if ((tx + ty) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(tx * ts, ty * ts, ts, ts),
            _grassMidPaint,
          );
        }
      }
    }

    // Cross-shaped stone shrine paths centered in the arena
    final midX = GameConfig.worldTilesX ~/ 2;
    final midY = GameConfig.worldTilesY ~/ 2;

    for (int ty = 2; ty < GameConfig.worldTilesY - 2; ty++) {
      for (int tx = midX - 2; tx <= midX + 1; tx++) {
        _drawStoneTile(canvas, tx * ts, ty * ts, ts);
      }
    }
    for (int tx = 2; tx < GameConfig.worldTilesX - 2; tx++) {
      for (int ty = midY - 2; ty <= midY + 1; ty++) {
        _drawStoneTile(canvas, tx * ts, ty * ts, ts);
      }
    }

    // Stone steps leading into the central courtyard
    for (int s = 0; s < 3; s++) {
      canvas.drawRect(
        Rect.fromLTWH((midX - 2) * ts + 2, (midY - 5) * ts + s * 6, ts * 4 - 4, 3),
        _stepLightPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH((midX - 2) * ts + 2, (midY + 4) * ts + s * 6, ts * 4 - 4, 3),
        _stepLightPaint,
      );
    }

    // Central shrine courtyard
    for (int ty = midY - 4; ty <= midY + 3; ty++) {
      for (int tx = midX - 4; tx <= midX + 3; tx++) {
        _drawStoneTile(canvas, tx * ts, ty * ts, ts);
      }
    }

    // Subtle moonlit mist bands
    canvas.drawRect(
      Rect.fromLTWH(0, (midY - 8) * ts, w, ts * 2),
      _mistPaint,
    );
    canvas.drawCircle(Offset(w * 0.72, h * 0.16), 96, _moonPaint);

    // Moss-covered stone statues / lantern pillars
    for (final (tx, ty) in _obstacles) {
      final x = tx * ts;
      final y = ty * ts;
      canvas.drawRect(Rect.fromLTWH(x + 2, y + 6, ts - 4, ts - 6), _pillarBasePaint);
      canvas.drawRect(Rect.fromLTWH(x + 2, y, ts - 4, ts - 12), _pillarTopPaint);
      canvas.drawRect(Rect.fromLTWH(x + 4, y + 2, 8, 4), _mossPaint);
      canvas.drawRect(Rect.fromLTWH(x + ts * 0.5 - 3, y + 7, 6, 6), _lanternBodyPaint);
    }

    // Crimson Torii gate at north entrance
    final txLeft = (midX - 3) * ts;
    final txRight = (midX + 2) * ts;
    final tyGate = (midY - 6) * ts;
    canvas.drawRect(Rect.fromLTWH(txLeft + 6, tyGate - 16, 12, 46), _toriiRedPaint);
    canvas.drawRect(Rect.fromLTWH(txRight + 14, tyGate - 16, 12, 46), _toriiRedPaint);
    canvas.drawRect(Rect.fromLTWH(txLeft - 4, tyGate - 22, (txRight - txLeft) + 40, 8), _toriiDarkRedPaint);
    canvas.drawRect(Rect.fromLTWH(txLeft + 2, tyGate - 10, (txRight - txLeft) + 28, 5), _toriiRedPaint);

    // Arena boundary indicator
    canvas.drawRect(Rect.fromLTWH(1, 1, w - 2, h - 2), _borderPaint);
  }

  void _drawStoneTile(Canvas canvas, double x, double y, double ts) {
    canvas.drawRect(Rect.fromLTWH(x, y, ts, ts), _stoneEdgePaint);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 1, ts - 2, ts - 2), _stoneBasePaint);
  }
}
