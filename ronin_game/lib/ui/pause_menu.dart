import 'package:material_ui/material_ui.dart';

/// Pause menu overlay using `assets/panels/pause_panel.png` and safe-area scrolling.
class PauseMenu extends StatelessWidget {
  const PauseMenu({
    super.key,
    required this.rainEnabled,
    required this.reduceFlashes,
    required this.onResume,
    required this.onToggleRain,
    required this.onToggleReduceFlashes,
    required this.onRestart,
    required this.onMainMenu,
  });

  final bool rainEnabled;
  final bool reduceFlashes;
  final VoidCallback onResume;
  final VoidCallback onToggleRain;
  final VoidCallback onToggleReduceFlashes;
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
              padding: const EdgeInsets.all(22),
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
                  const SizedBox(height: 14),
                  _MenuBtn(label: 'RESUME', color: const Color(0xFF00695C), onTap: onResume),
                  const SizedBox(height: 8),
                  _MenuBtn(
                    label: rainEnabled ? 'RAIN: ON' : 'RAIN: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleRain,
                  ),
                  const SizedBox(height: 8),
                  _MenuBtn(
                    label: reduceFlashes ? 'REDUCE FLASHES: ON' : 'REDUCE FLASHES: OFF',
                    color: const Color(0xFF143138),
                    onTap: onToggleReduceFlashes,
                  ),
                  const SizedBox(height: 8),
                  _MenuBtn(label: 'RESTART', color: const Color(0xFF263238), onTap: onRestart),
                  const SizedBox(height: 8),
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
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
