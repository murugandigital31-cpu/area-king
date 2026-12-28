import 'dart:math' as math;
import '../models/game_models.dart';

class AntiCheatCheck {
  final bool flagged;
  final String? reason;

  const AntiCheatCheck.ok()
      : flagged = false,
        reason = null;

  const AntiCheatCheck.flagged(this.reason) : flagged = true;
}

/// Core GDD v1.0 rule math: Crown Shield Decay, Rank Titles, and Anti-Cheat checks.
class GameRulesService {
  /// Shield decays -15% every 12h without defense, down to a 25% floor.
  static int computeDecayedShield({
    required int currentShieldPct,
    required DateTime lastDefendedAt,
    DateTime? now,
  }) {
    final elapsedHours =
        (now ?? DateTime.now()).difference(lastDefendedAt).inMinutes / 60.0;
    if (elapsedHours <= 0) return currentShieldPct.clamp(25, 100);
    final decaySteps = (elapsedHours / 12.0).floor();
    return (currentShieldPct - decaySteps * 15).clamp(25, 100);
  }

  /// Lower Crown Shield reduces the Ghost target score by up to 15%.
  static int effectiveBossTarget({
    required int highScore,
    required int shieldPct,
  }) {
    final clamped = shieldPct.clamp(25, 100);
    final decayReduction = ((100 - clamped) / 100.0) * 0.15;
    return (highScore * (1.0 - decayReduction)).round();
  }

  /// Player lifetime XP rank ladder.
  static String rankTitleForXp(int xp) {
    if (xp >= 15000) return 'Town Legend';
    if (xp >= 6000) return 'Area King';
    if (xp >= 2000) return 'Turf Captain';
    if (xp >= 500) return 'Block Runner';
    return 'Street Rookie';
  }

  /// Client-side mirror of Supabase Edge Function `validate-match-score`.
  static AntiCheatCheck validateScore({
    required MicroGameType gameType,
    required int score,
    required int durationMs,
    List<int>? tapIntervalsMs,
    bool isMockLocation = false,
  }) {
    if (isMockLocation) {
      return const AntiCheatCheck.flagged(
        'Mock GPS provider detected — territory capture blocked',
      );
    }

    final (maxScore, maxPerSec, minDurMs) = switch (gameType) {
      MicroGameType.fastTap => (180, 18.0, 8500),
      MicroGameType.compassLock => (360, 32.0, 9000),
      MicroGameType.passBomb => (140, 14.0, 6000),
    };

    if (durationMs < minDurMs) {
      return const AntiCheatCheck.flagged(
        'Match duration below physical minimum',
      );
    }

    final seconds = math.max(durationMs / 1000.0, 1.0);
    if (score < 0 || score > maxScore || (score / seconds) > maxPerSec) {
      return AntiCheatCheck.flagged(
        'Score $score exceeds human ceiling ($maxScore max) for ${gameType.displayName}',
      );
    }

    if (gameType == MicroGameType.fastTap &&
        tapIntervalsMs != null &&
        tapIntervalsMs.length >= 20) {
      final mean =
          tapIntervalsMs.reduce((a, b) => a + b) / tapIntervalsMs.length;
      final variance = tapIntervalsMs
              .map((v) => math.pow(v - mean, 2))
              .reduce((a, b) => a + b) /
          tapIntervalsMs.length;
      final stdDev = math.sqrt(variance);
      if (mean < 75 && stdDev < 4.5) {
        return const AntiCheatCheck.flagged(
          'Robotic zero-variance tap cadence detected (auto-clicker)',
        );
      }
    }

    return const AntiCheatCheck.ok();
  }
}
