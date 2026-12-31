import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

/// Renders soft warm-amber glows around shrine paper & stone lanterns
/// with subtle organic flicker.
class LanternGlowLayer extends Component {
  LanternGlowLayer({required this.lanternPositions})
      : super(priority: 900000);

  final List<Vector2> lanternPositions;
  double _time = 0;

  static final Paint _outerGlow = Paint()
    ..color = const Color(0x1AFF9800)
    ..blendMode = BlendMode.plus;
  static final Paint _midGlow = Paint()
    ..color = const Color(0x2EFFB74D)
    ..blendMode = BlendMode.plus;
  static final Paint _coreGlow = Paint()
    ..color = const Color(0x44FFE082)
    ..blendMode = BlendMode.plus;

  void step(double dt) {
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < lanternPositions.length; i++) {
      final pos = lanternPositions[i];
      final flicker = 1.0 + 0.06 * math.sin(_time * 4.5 + i * 1.7);
      final center = Offset(pos.x, pos.y);
      canvas.drawCircle(center, 34 * flicker, _outerGlow);
      canvas.drawCircle(center, 20 * flicker, _midGlow);
      canvas.drawCircle(center, 8 * flicker, _coreGlow);
    }
  }
}
