import 'package:material_ui/material_ui.dart';

/// Focus Mode blue edge vignette & Player Damage red edge vignette using
/// the V4/VFX Pack PNG overlays.
class FocusOverlay extends StatelessWidget {
  const FocusOverlay({
    super.key,
    required this.focusActive,
    required this.damageFlashOpacity,
    this.reduceFlashes = false,
  });

  final bool focusActive;
  final double damageFlashOpacity;
  final bool reduceFlashes;

  @override
  Widget build(BuildContext context) {
    final dmgAlpha = (reduceFlashes ? damageFlashOpacity * 0.45 : damageFlashOpacity)
        .clamp(0.0, 1.0);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (focusActive)
            Opacity(
              opacity: reduceFlashes ? 0.45 : 0.80,
              child: Image.asset(
                'assets/vfx/ui/focus_vignette.png',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
            ),
          if (dmgAlpha > 0.01)
            Opacity(
              opacity: dmgAlpha,
              child: Image.asset(
                'assets/vfx/ui/damage_vignette.png',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
            ),
        ],
      ),
    );
  }
}
