import 'package:material_ui/material_ui.dart';

/// Focus/Bullet Time blue edge vignette, Player Damage red vignette,
/// Lightning flash / dim-and-tint / warning brighten, and Blackout darkness
/// with a shrinking personal light radius around the player.
class FocusOverlay extends StatelessWidget {
  const FocusOverlay({
    super.key,
    required this.focusActive,
    required this.damageFlashOpacity,
    this.reduceFlashes = false,
    this.lightningFlashOpacity = 0.0,
    this.lightningDimTintOpacity = 0.0,
    this.lightningWarningOpacity = 0.0,
    this.blackoutOpacity = 0.0,
    this.playerLightRadius = 124.0,
  });

  final bool focusActive;
  final double damageFlashOpacity;
  final bool reduceFlashes;
  final double lightningFlashOpacity;
  final double lightningDimTintOpacity;
  final double lightningWarningOpacity;
  final double blackoutOpacity;
  final double playerLightRadius;

  @override
  Widget build(BuildContext context) {
    final dmgAlpha = (reduceFlashes ? damageFlashOpacity * 0.45 : damageFlashOpacity)
        .clamp(0.0, 1.0);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (blackoutOpacity > 0.01)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: (playerLightRadius / 220.0).clamp(0.22, 0.75),
                  colors: [
                    Color.fromRGBO(2, 6, 10, (blackoutOpacity * 0.15).clamp(0.0, 1.0)),
                    Color.fromRGBO(2, 6, 10, blackoutOpacity.clamp(0.0, 0.92)),
                  ],
                  stops: const [0.35, 1.0],
                ),
              ),
            ),
          if (lightningWarningOpacity > 0.005)
            ColoredBox(
              color: Color.fromRGBO(190, 220, 255, lightningWarningOpacity.clamp(0.0, 0.25)),
            ),
          if (lightningFlashOpacity > 0.005)
            ColoredBox(
              color: Color.fromRGBO(235, 245, 255, lightningFlashOpacity.clamp(0.0, 0.35)),
            ),
          if (lightningDimTintOpacity > 0.005)
            ColoredBox(
              color: Color.fromRGBO(30, 50, 80, lightningDimTintOpacity.clamp(0.0, 0.35)),
            ),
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
