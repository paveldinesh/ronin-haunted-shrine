import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import '../../config/game_config.dart';

/// Renders pulsing warm-amber lantern glows (`sprites/effects/lantern_glow.png`)
/// and subtle layered drifting mist (`sprites/effects/mist.png`).
class LanternGlowLayer extends Component {
  LanternGlowLayer({required this.lanternPositions})
      : super(priority: 900000);

  final List<Vector2> lanternPositions;
  final List<Vector2> wraithPositions = <Vector2>[];
  double ambientDimFactor = 1.0;
  double _time = 0;
  List<Sprite>? _glowFrames;
  Sprite? _mistSprite;

  static final Paint _glowPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..blendMode = BlendMode.plus;
  static final Paint _mistFarPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..color = const Color(0x1C80CBC4);
  static final Paint _mistNearPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..color = const Color(0x24B2DFDB);
  static final Paint _fallbackGlow = Paint()
    ..color = const Color(0x2EFFB74D)
    ..blendMode = BlendMode.plus;

  @override
  Future<void> onLoad() async {
    final g = findGame();
    if (g != null) {
      try {
        final glowImg = await g.images.load('sprites/effects/lantern_glow.png');
        _glowFrames = List<Sprite>.generate(
          8,
          (i) => Sprite(
            glowImg,
            srcPosition: Vector2(i * 64.0, 0),
            srcSize: Vector2.all(64),
          ),
          growable: false,
        );
        _mistSprite = Sprite(await g.images.load('sprites/effects/mist.png'));
      } catch (_) {}
    }
  }

  void step(double dt, {List<Vector2>? activeWraiths}) {
    _time += dt;
    wraithPositions.clear();
    if (activeWraiths != null) {
      wraithPositions.addAll(activeWraiths);
    }
  }

  /// Returns the brightness multiplier [0.15..1.0] for lantern at [pos]
  /// when nearby Lantern Wraiths dim it.
  double lanternBrightnessAt(Vector2 pos) {
    double dim = ambientDimFactor;
    const double dimRadius2 = 96.0 * 96.0;
    for (int i = 0; i < wraithPositions.length; i++) {
      final w = wraithPositions[i];
      final dx = pos.x - w.x;
      final dy = pos.y - w.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < dimRadius2) {
        final proximity = 1.0 - (d2 / dimRadius2);
        final wraithFactor = (1.0 - 0.72 * proximity).clamp(0.20, 1.0);
        if (wraithFactor < dim) dim = wraithFactor;
      }
    }
    return dim.clamp(0.15, 1.0);
  }

  @override
  void render(Canvas canvas) {
    final frames = _glowFrames;
    for (int i = 0; i < lanternPositions.length; i++) {
      final pos = lanternPositions[i];
      final brightness = lanternBrightnessAt(pos);
      if (frames != null && frames.isNotEmpty) {
        final idx = ((_time / 0.12).floor() + i) % frames.length;
        final pulse = (52.0 + 4.0 * math.sin(_time * 3.8 + i * 1.4)) *
            (0.65 + 0.35 * brightness);
        final paint = brightness >= 0.99
            ? _glowPaint
            : (Paint()
              ..filterQuality = FilterQuality.none
              ..blendMode = BlendMode.plus
              ..color = Color.fromRGBO(255, 255, 255, brightness));
        frames[idx].render(
          canvas,
          position: Vector2(pos.x - pulse * 0.5, pos.y - pulse * 0.5),
          size: Vector2.all(pulse),
          overridePaint: paint,
        );
      } else {
        canvas.drawCircle(
          Offset(pos.x, pos.y),
          20 * brightness,
          _fallbackGlow,
        );
      }
    }

    final mist = _mistSprite;
    if (mist != null) {
      final drift1 = math.sin(_time * 0.28) * 42.0;
      final drift2 = math.cos(_time * 0.22) * 36.0;
      mist.render(
        canvas,
        position: Vector2(GameConfig.worldWidth * 0.22 + drift1, GameConfig.worldHeight * 0.36),
        size: Vector2(220, 68),
        overridePaint: _mistFarPaint,
      );
      mist.render(
        canvas,
        position: Vector2(GameConfig.worldWidth * 0.58 + drift2, GameConfig.worldHeight * 0.64),
        size: Vector2(200, 60),
        overridePaint: _mistNearPaint,
      );
    }
  }
}
