import 'package:material_ui/material_ui.dart';

/// Blue screen-edge vignette tint shown while Focus Mode is active.
class FocusOverlay extends StatelessWidget {
  const FocusOverlay({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return IgnorePointer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 0.95,
            colors: [
              Color(0x00000000),
              Color(0x331E88E5),
              Color(0x880D47A1),
            ],
            stops: [0.55, 0.82, 1.0],
          ),
        ),
      ),
    );
  }
}
