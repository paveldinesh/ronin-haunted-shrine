import 'package:material_ui/material_ui.dart';

/// Pause menu overlay with Resume, Rain toggle, Reduce Flashes toggle, Restart, and Main Menu.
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
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xEE0E2329),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF4DB6AC), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: Color(0xFFE0F2F1),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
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
