import 'package:material_ui/material_ui.dart';
import '../game/score_manager.dart';

/// Local best-score screen showing Standard and Survival records.
class BestScoresModal extends StatelessWidget {
  const BestScoresModal({
    super.key,
    required this.standardBest,
    required this.survivalBest,
    required this.onClose,
  });

  final ModeBestScore standardBest;
  final ModeBestScore survivalBest;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xDD071317),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xEE0C1D24),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF4DD0E1), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LOCAL BEST SCORES',
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeScoreCard(
                          title: 'STANDARD',
                          accent: const Color(0xFF4DD0E1),
                          record: standardBest,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeScoreCard(
                          title: 'SURVIVAL',
                          accent: const Color(0xFFFF7043),
                          record: survivalBest,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: onClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00695C),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      'BACK',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 12),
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

class _ModeScoreCard extends StatelessWidget {
  const _ModeScoreCard({
    required this.title,
    required this.accent,
    required this.record,
  });

  final String title;
  final Color accent;
  final ModeBestScore record;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x99071317),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'SCORE: ${record.score}\n'
            'RANK:  ${record.rank}\n'
            'KILLS: ${record.kills}\n'
            'TIME:  ${ModeBestScore.formatDuration(record.bestTimeSeconds)}',
            style: const TextStyle(
              color: Color(0xFFE0F2F1),
              fontSize: 11,
              height: 1.45,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
