import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';
import '../../config/game_config.dart';

/// Left-side on-screen virtual joystick for 8-direction movement.
class JoystickPad extends StatefulWidget {
  const JoystickPad({super.key, required this.onChanged});

  final ValueChanged<Vector2> onChanged;

  @override
  State<JoystickPad> createState() => _JoystickPadState();
}

class _JoystickPadState extends State<JoystickPad> {
  Offset _knobOffset = Offset.zero;

  void _updateInput(Offset localPos) {
    const r = GameConfig.joystickRadius;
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
    const size = GameConfig.joystickRadius * 2;
    const knobSize = 44.0;

    return GestureDetector(
      onPanStart: (d) => _updateInput(d.localPosition),
      onPanUpdate: (d) => _updateInput(d.localPosition),
      onPanEnd: (_) => _resetInput(),
      onPanCancel: _resetInput,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x33143138),
          border: Border.all(color: const Color(0x6680CBC4), width: 2),
        ),
        child: Center(
          child: Transform.translate(
            offset: _knobOffset,
            child: Container(
              width: knobSize,
              height: knobSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x884DB6AC),
                border: Border.all(color: const Color(0xCCFFFFFF), width: 1.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
