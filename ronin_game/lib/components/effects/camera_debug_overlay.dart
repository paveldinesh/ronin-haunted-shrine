import 'dart:ui';

import 'package:flame/components.dart';
import '../../game/camera_controller.dart';

/// Optional debug overlay (default off, toggled in Pause/Settings) showing:
/// - Logical camera center (cyan cross)
/// - Rendered shaken center (yellow cross, when shaking)
/// - Player torso target (green dot)
/// - 40x24 dead zone rectangle (cyan box)
class CameraDebugOverlay extends Component {
  CameraDebugOverlay({
    required this.cameraController,
    required this.getPlayerTarget,
  }) : super(priority: 999998);

  final CameraController cameraController;
  final Vector2 Function() getPlayerTarget;

  bool enabled = false;

  static final Paint _dzPaint = Paint()
    ..color = const Color(0xAA00E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  static final Paint _logicalPaint = Paint()
    ..color = const Color(0xFF00E5FF)
    ..strokeWidth = 1.2;
  static final Paint _renderedPaint = Paint()
    ..color = const Color(0xFFFFEA00)
    ..strokeWidth = 1.2;
  static final Paint _targetPaint = Paint()..color = const Color(0xFF69F0AE);

  @override
  void render(Canvas canvas) {
    if (!enabled) return;

    final log = cameraController.logicalPos;
    final ren = cameraController.renderedPos;
    final tgt = getPlayerTarget();

    // Dead zone rectangle centered on logical camera
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(log.x, log.y),
        width: cameraController.deadZoneWidth,
        height: cameraController.deadZoneHeight,
      ),
      _dzPaint,
    );

    // Logical camera center cross
    canvas.drawLine(Offset(log.x - 6, log.y), Offset(log.x + 6, log.y), _logicalPaint);
    canvas.drawLine(Offset(log.x, log.y - 6), Offset(log.x, log.y + 6), _logicalPaint);

    // Rendered shaken center cross (if offset)
    if ((ren.x - log.x).abs() > 0.05 || (ren.y - log.y).abs() > 0.05) {
      canvas.drawLine(Offset(ren.x - 4, ren.y - 4), Offset(ren.x + 4, ren.y + 4), _renderedPaint);
      canvas.drawLine(Offset(ren.x - 4, ren.y + 4), Offset(ren.x + 4, ren.y - 4), _renderedPaint);
    }

    // Player torso target dot
    canvas.drawCircle(Offset(tgt.x, tgt.y), 2.5, _targetPaint);
  }
}
