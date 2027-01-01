import 'package:material_ui/material_ui.dart';

/// Victory / Defeat overlay using `assets/panels/game_over_panel.png`.
class GameOverScreen extends StatelessWidget {
  const GameOverScreen({
    super.key,
    required this.victory,
    required this.level,
    required this.kills,
    this.score = 0,
    required this.hasShrineBlade,
    required this.onRestart,
  });

  final bool victory;
  final int level;
  final int kills;
  final int score;
  final bool hasShrineBlade;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final accent = victory ? const Color(0xFFAB47BC) : const Color(0xFFE53935);
    return Container(
      color: const Color(0xDD071317),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                image: const DecorationImage(
                  image: AssetImage('assets/panels/game_over_panel.png'),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                ),
                borderRadius: BorderRadius.circular(10),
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
                    'RANK: $level  |  KILLS: $kills  |  SCORE: $score${hasShrineBlade ? '  |  SHRINE BLADE' : ''}',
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
        ),
      ),
    );
  }
}
