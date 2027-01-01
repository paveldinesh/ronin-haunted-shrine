import 'dart:convert';
import 'dart:io';

enum GameMode { standard, survival }

class ModeBestScore {
  const ModeBestScore({
    this.score = 0,
    this.rank = 1,
    this.kills = 0,
    this.bestTimeSeconds = 0.0,
  });

  final int score;
  final int rank;
  final int kills;
  final double bestTimeSeconds;

  Map<String, dynamic> toJson() => {
        'score': score,
        'rank': rank,
        'kills': kills,
        'bestTimeSeconds': bestTimeSeconds,
      };

  factory ModeBestScore.fromJson(Map<String, dynamic> json) => ModeBestScore(
        score: (json['score'] as num? ?? 0).toInt(),
        rank: (json['rank'] as num? ?? 1).toInt(),
        kills: (json['kills'] as num? ?? 0).toInt(),
        bestTimeSeconds: (json['bestTimeSeconds'] as num? ?? 0.0).toDouble(),
      );

  static String formatDuration(double seconds) {
    final total = seconds.round().clamp(0, 359999);
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Tracks run score, consecutive-kill combos, katana multi-kill bonuses,
/// and local best scores per [GameMode].
class ScoreManager {
  ScoreManager({String? storagePath})
      : _storagePath =
            storagePath ?? '${Directory.systemTemp.path}/ronin_best_scores.json';

  final String _storagePath;

  int score = 0;
  int comboCount = 0;
  double comboTimer = 0.0;
  double runTimeSeconds = 0.0;

  static const double comboWindowSec = 3.5;

  final Map<GameMode, ModeBestScore> bestByMode = {
    GameMode.standard: const ModeBestScore(),
    GameMode.survival: const ModeBestScore(),
  };

  int get comboMultiplier => (1 + (comboCount ~/ 5)).clamp(1, 5);

  void resetRun() {
    score = 0;
    comboCount = 0;
    comboTimer = 0.0;
    runTimeSeconds = 0.0;
  }

  void step(double dt) {
    runTimeSeconds += dt;
    if (comboTimer > 0) {
      comboTimer -= dt;
      if (comboTimer <= 0) {
        comboTimer = 0.0;
        comboCount = 0;
      }
    }
  }

  /// Registers a single zombie kill, updating consecutive combo & score.
  void registerKill({bool fromKatana = false}) {
    comboCount++;
    comboTimer = comboWindowSec;
    final base = fromKatana ? 120 : 100;
    score += base * comboMultiplier;
  }

  /// Awards bonus points when a single katana swing kills >= 2 zombies.
  void registerKatanaMultiKill(int killsInSwing) {
    if (killsInSwing >= 2) {
      score += 50 * (killsInSwing - 1) * comboMultiplier;
    }
  }

  void recordRunResult({
    required GameMode mode,
    required int rank,
    required int kills,
  }) {
    final prev = bestByMode[mode] ?? const ModeBestScore();
    final isNewBestScore = score > prev.score;
    bestByMode[mode] = ModeBestScore(
      score: isNewBestScore ? score : prev.score,
      rank: rank > prev.rank ? rank : prev.rank,
      kills: kills > prev.kills ? kills : prev.kills,
      bestTimeSeconds: isNewBestScore
          ? runTimeSeconds
          : (prev.score == 0 ? runTimeSeconds : prev.bestTimeSeconds),
    );
    saveLocal();
  }

  void loadLocal() {
    try {
      final f = File(_storagePath);
      if (!f.existsSync()) return;
      final decoded = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      if (decoded['standard'] is Map<String, dynamic>) {
        bestByMode[GameMode.standard] =
            ModeBestScore.fromJson(decoded['standard'] as Map<String, dynamic>);
      }
      if (decoded['survival'] is Map<String, dynamic>) {
        bestByMode[GameMode.survival] =
            ModeBestScore.fromJson(decoded['survival'] as Map<String, dynamic>);
      }
    } catch (_) {}
  }

  void saveLocal() {
    try {
      final f = File(_storagePath);
      f.writeAsStringSync(
        jsonEncode({
          'standard': (bestByMode[GameMode.standard] ?? const ModeBestScore()).toJson(),
          'survival': (bestByMode[GameMode.survival] ?? const ModeBestScore()).toJson(),
        }),
      );
    } catch (_) {}
  }
}
