import 'package:material_ui/material_ui.dart';

/// Victory / Defeat overlay shown when the run ends.
class GameOverScreen extends StatelessWidget {
  const GameOverScreen({
    super.key,
    required this.victory,
    required this.level,
    required this.kills,
    required this.hasShrineBlade,
    required this.onRestart,
  });

  final bool victory;
  final int level;
  final int kills;
  final bool hasShrineBlade;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final accent = victory ? const Color(0xFFAB47BC) : const Color(0xFFE53935);
    return Container(
      color: const Color(0xDD071317),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xEE0E2329),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                victory ? 'SHRINE PURIFIED' : 'FALLEN IN BATTLE',
                style: TextStyle(
                  color: accent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                victory
                    ? 'You defeated the Cursed Guardian and claimed the Shrine Blade!'
                    : 'The haunted shrine claimed another ronin.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Text(
                'LEVEL: $level   |   KILLS: $kills${hasShrineBlade ? '   |   SHRINE BLADE' : ''}',
                style: const TextStyle(
                  color: Color(0xFFE0F2F1),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onRestart,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                ),
                child: const Text(
                  'PLAY AGAIN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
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
