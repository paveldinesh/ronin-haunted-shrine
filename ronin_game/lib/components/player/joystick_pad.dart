import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';
import '../../config/game_config.dart';

/// Left-side on-screen virtual joystick using V4/Menu UI pixel-art graphics.
class JoystickPad extends StatefulWidget {
  const JoystickPad({
    super.key,
    required this.onChanged,
    this.knobOffsetOverride,
    this.scale = 1.0,
  });

  final ValueChanged<Vector2> onChanged;
  final Offset? knobOffsetOverride;
  final double scale;

  @override
  State<JoystickPad> createState() => _JoystickPadState();
}

class _JoystickPadState extends State<JoystickPad> {
  Offset _knobOffset = Offset.zero;

  void _updateInput(Offset localPos) {
    final r = GameConfig.joystickRadius * widget.scale;
    final delta = Offset(localPos.dx - r, localPos.dy - r);
    final dist = delta.distance;
    final clamped = dist > r ? delta * (r / dist) : delta;

    setState(() {
      _knobOffset = clamped;
    });

    final normDist = (dist / r).clamp(0.0, 1.0);
    if (normDist < GameConfig.joystickDeadzone) {
      widget.onChanged(Vector2.zero());
    } else {
      final dir = Vector2(clamped.dx / r, clamped.dy / r);
      widget.onChanged(dir);
    }
  }

  void _resetInput() {
    setState(() {
      _knobOffset = Offset.zero;
    });
    widget.onChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    final size = GameConfig.joystickRadius * 2 * widget.scale;
    final knobSize = 38.0 * widget.scale;

    return GestureDetector(
      onPanStart: (d) => _updateInput(d.localPosition),
      onPanUpdate: (d) => _updateInput(d.localPosition),
      onPanEnd: (_) => _resetInput(),
      onPanCancel: _resetInput,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 0.85,
              child: Image.asset(
                'assets/controls/joystick_base.png',
                width: size,
                height: size,
                filterQuality: FilterQuality.none,
              ),
            ),
            Transform.translate(
              offset: widget.knobOffsetOverride ?? _knobOffset,
              child: Image.asset(
                'assets/controls/joystick_knob.png',
                width: knobSize,
                height: knobSize,
                filterQuality: FilterQuality.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
