import 'package:material_ui/material_ui.dart';

/// Pause menu overlay with camera mode, debug camera, custom layout,
/// rain, and reduce-flashes settings.
class PauseMenu extends StatelessWidget {
  const PauseMenu({
    super.key,
    required this.rainEnabled,
    required this.reduceFlashes,
    required this.blackoutEnabled,
    required this.brightness,
    required this.debugCamera,
    required this.cameraMode,
    required this.onResume,
    required this.onToggleRain,
    required this.onToggleReduceFlashes,
    required this.onToggleBlackout,
    required this.onBrightnessChanged,
    required this.onToggleDebugCamera,
    required this.onToggleCameraMode,
    required this.onOpenCustomLayout,
    required this.onRestart,
    required this.onMainMenu,
  });

  final bool rainEnabled;
  final bool reduceFlashes;
  final bool blackoutEnabled;
  final double brightness;
  final bool debugCamera;
  final String cameraMode;
  final VoidCallback onResume;
  final VoidCallback onToggleRain;
  final VoidCallback onToggleReduceFlashes;
  final VoidCallback onToggleBlackout;
  final ValueChanged<double> onBrightnessChanged;
  final VoidCallback onToggleDebugCamera;
  final VoidCallback onToggleCameraMode;
  final VoidCallback onOpenCustomLayout;
  final VoidCallback onRestart;
  final VoidCallback onMainMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC071317),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage('assets/panels/pause_panel.png'),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'PAUSED',
                    style: TextStyle(
                      color: Color(0xFFFFE082),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuBtn(label: 'RESUME', color: const Color(0xFF00695C), onTap: onResume),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: 'CAMERA: ${cameraMode.toUpperCase()}',
                    color: const Color(0xFF143138),
                    onTap: onToggleCameraMode,
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: debugCamera ? 'DEBUG CAMERA: ON' : 'DEBUG CAMERA: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleDebugCamera,
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: 'CUSTOM LAYOUT',
                    color: const Color(0xFF143138),
                    onTap: onOpenCustomLayout,
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: rainEnabled ? 'RAIN: ON' : 'RAIN: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleRain,
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: reduceFlashes ? 'REDUCE FLASHES: ON' : 'REDUCE FLASHES: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleReduceFlashes,
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(
                    label: blackoutEnabled ? 'BLACKOUT MODE: ON' : 'BLACKOUT MODE: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleBlackout,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text(
                        'BRIGHTNESS',
                        style: TextStyle(
                          color: Color(0xFFB2DFDB),
                          fontSize: 10,
                          fontFamily: 'monospace',
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: brightness.clamp(0.5, 1.5),
                          min: 0.5,
                          max: 1.5,
                          activeColor: const Color(0xFF4DD0E1),
                          onChanged: onBrightnessChanged,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _MenuBtn(label: 'RESTART', color: const Color(0xFF263238), onTap: onRestart),
                  const SizedBox(height: 6),
                  _MenuBtn(label: 'MAIN MENU', color: const Color(0xFF37474F), onTap: onMainMenu),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuBtn extends StatelessWidget {
  const _MenuBtn({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
