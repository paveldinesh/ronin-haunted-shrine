// Ronin game starter (Flame). Untested: run `flutter analyze` and fix any API mismatches.
import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

void main() {
  final game = RoninGame();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Stack(
          children: [
            GameWidget(game: game),
            Positioned(
              left: 24,
              bottom: 24,
              child: MovePad(onChanged: (v) => game.moveInput.setFrom(v)),
            ),
          ],
        ),
      ),
    ),
  );
}

class RoninGame extends FlameGame {
  static const double speed = 120; // world units per second

  /// Set by the on-screen joystick. Length 0 to 1.
  final Vector2 moveInput = Vector2.zero();

  late final SpriteComponent player;

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/';
    // Pixel-perfect: fixed virtual screen scaled to the phone.
    camera.viewport = FixedResolutionViewport(resolution: Vector2(320, 180));

    final sprite = await loadSprite('ronin_64px.png');
    player = SpriteComponent(
      sprite: sprite,
      size: Vector2.all(64),
      anchor: Anchor.center,
      position: Vector2.zero(),
    )..paint = (Paint()..filterQuality = FilterQuality.none);
    world.add(player);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (moveInput.length2 > 0) {
      player.position += moveInput * speed * dt;
    }
  }
}

/// A simple on-screen joystick. Replace with a polished pad later.
class MovePad extends StatelessWidget {
  const MovePad({super.key, required this.onChanged});

  final ValueChanged<Vector2> onChanged;
  static const double radius = 60;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) {
        final v = Vector2(d.localPosition.dx - radius, d.localPosition.dy - radius);
        onChanged(v.length > radius ? v.normalized() : v / radius);
      },
      onPanEnd: (_) => onChanged(Vector2.zero()),
      child: Container(
        width: radius * 2,
        height: radius * 2,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white24,
        ),
      ),
    );
  }
}
