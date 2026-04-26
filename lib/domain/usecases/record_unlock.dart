import '../../core/constants/app_constants.dart';
import '../../core/utils/result.dart';
import '../entities/challenge_session.dart';
import '../entities/difficulty.dart';
import '../entities/user_stats.dart';
import '../repositories/blocker_repository.dart';
import '../repositories/stats_repository.dart';

/// Applies a resolved [ChallengeSession] to stats + native grace window.
class RecordUnlock {
  const RecordUnlock({
    required StatsRepository stats,
    required BlockerRepository blocker,
  })  : _stats = stats,
        _blocker = blocker;

  final StatsRepository _stats;
  final BlockerRepository _blocker;

  Future<Result<UserStats>> call(
    ChallengeSession session, {
    required Difficulty difficulty,
    bool usedToken = false,
  }) async {
    switch (session.outcome) {
      case ChallengeOutcome.correct:
        final timeToSolve =
            session.timeToSolve ?? const Duration(seconds: 0);
        final updated = await _stats.recordSuccess(
          package: session.blockedPackage,
          timeToSolve: timeToSolve,
          difficulty: difficulty,
          teaserType: session.teaser.type,
          usedToken: usedToken,
        );
        if (session.blockedPackage != null && updated.isOk) {
          await _blocker.allowTemporary(
            session.blockedPackage!,
            AppConstants.unlockGrace,
          );
        }
        return updated;
      case ChallengeOutcome.skipped:
        final updated = await _stats.recordSkip(
          package: session.blockedPackage,
          difficulty: difficulty,
          teaserType: session.teaser.type,
        );
        if (session.blockedPackage != null && updated.isOk) {
          await _blocker.allowTemporary(
            session.blockedPackage!,
            AppConstants.unlockGrace,
          );
        }
        return updated;
      case ChallengeOutcome.incorrect:
      case ChallengeOutcome.timedOut:
        return _stats.recordFailure(
          difficulty: difficulty,
          teaserType: session.teaser.type,
        );
      case ChallengeOutcome.pending:
        return Result.ok(await _stats.currentStats());
    }
  }
}
