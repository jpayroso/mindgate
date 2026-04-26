import '../../core/constants/app_constants.dart';
import '../entities/challenge_session.dart';
import '../entities/difficulty.dart';

/// Pure policy that decides whether the next challenge should step up,
/// step down, or hold the user's current [Difficulty] based on their
/// recent resolved outcomes.
///
/// The rules are intentionally simple and deterministic so users feel
/// the engine "just getting it" instead of flailing:
///
/// * Anything >= [AppConstants.adaptivePromoteThreshold] success ratio
///   across the last [AppConstants.adaptiveWindow] outcomes → promote.
/// * Anything <= [AppConstants.adaptiveDemoteThreshold] → demote.
/// * Not enough samples yet (< 4) → hold the current difficulty so new
///   users don't get whiplashed on their 2nd attempt.
class AdaptiveDifficulty {
  const AdaptiveDifficulty();

  /// Returns the next difficulty to use. Never returns null — always a
  /// safe choice the caller can hand to the teaser repository.
  Difficulty resolve({
    required Difficulty current,
    required List<ChallengeOutcome> recent,
    bool enabled = true,
  }) {
    if (!enabled || recent.length < 4) return current;

    final successes = recent
        .where((o) => o == ChallengeOutcome.correct)
        .length;
    final ratio = successes / recent.length;

    if (ratio >= AppConstants.adaptivePromoteThreshold) {
      return _step(current, up: true);
    }
    if (ratio <= AppConstants.adaptiveDemoteThreshold) {
      return _step(current, up: false);
    }
    return current;
  }

  Difficulty _step(Difficulty current, {required bool up}) {
    final index = Difficulty.values.indexOf(current);
    final nextIndex = up ? index + 1 : index - 1;
    if (nextIndex < 0 || nextIndex >= Difficulty.values.length) {
      return current;
    }
    return Difficulty.values[nextIndex];
  }
}
