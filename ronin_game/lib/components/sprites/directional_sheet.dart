import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';

/// Helper for slicing 8-direction sprite sheets matching `sprite_manifest.json`
/// (`directionOrder: ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]`).
class DirectionalSheet {
  DirectionalSheet._();

  /// Maps a 2D direction vector to row index 0..7 (`S, SW, W, NW, N, NE, E, SE`).
  static int directionRow(Vector2 dir) {
    if (dir.length2 == 0) return 0; // S
    // atan2(y, x): 0=E, pi/2=S, pi=W, -pi/2=N
    final deg = math.atan2(dir.y, dir.x) * 180.0 / math.pi;
    // Shift so S (+90 deg) is 0, increasing clockwise: S(0), SW(1), W(2), NW(3), N(4), NE(5), E(6), SE(7)
    final shifted = ((deg - 90.0) % 360.0 + 360.0) % 360.0;
    return ((shifted + 22.5) ~/ 45.0) % 8;
  }

  /// Loads 8 [SpriteAnimation]s (one per direction row) from [assetPath].
  static Future<List<SpriteAnimation>> load8Dir(
    FlameGame game,
    String assetPath, {
    required int columns,
    required double frameSize,
    required double stepTime,
    bool loop = true,
  }) async {
    final image = await game.images.load(assetPath);
    final size = Vector2.all(frameSize);
    return List<SpriteAnimation>.generate(8, (row) {
      return SpriteAnimation.fromFrameData(
        image,
        SpriteAnimationData.sequenced(
          amount: columns,
          stepTime: stepTime,
          textureSize: size,
          texturePosition: Vector2(0, row * frameSize),
          loop: loop,
        ),
      );
    }, growable: false);
  }
}
