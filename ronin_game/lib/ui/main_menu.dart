import 'package:material_ui/material_ui.dart';

/// Main menu screen for the Ronin Zombie game.
class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.rainEnabled,
    required this.onStart,
    required this.onToggleRain,
  });

  final bool rainEnabled;
  final VoidCallback onStart;
  final VoidCallback onToggleRain;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xEE071317),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0E2329),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF4DB6AC), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'RONIN: HAUNTED SHRINE',
                style: TextStyle(
                  color: Color(0xFFE0F2F1),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Survive the cursed samurai horde. Reach Level 5 and defeat the Shrine Guardian.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onStart,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE65100),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 36,
                    vertical: 12,
                  ),
                ),
                child: const Text(
                  'START RUN',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onToggleRain,
                child: Text(
                  rainEnabled ? 'RAIN EFFECTS: ON' : 'RAIN EFFECTS: OFF',
                  style: const TextStyle(
                    color: Color(0xFF80CBC4),
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
