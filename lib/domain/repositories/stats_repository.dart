import '../../core/utils/result.dart';
import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';
import '../entities/unlock_record.dart';
import '../entities/user_stats.dart';

abstract class StatsRepository {
  Stream<UserStats> watchStats();
  Future<UserStats> currentStats();

  Future<Result<UserStats>> recordSuccess({
    required String? package,
    required Duration timeToSolve,
    required Difficulty difficulty,
    required TeaserType teaserType,
    required bool usedToken,
  });

  Future<Result<UserStats>> recordFailure({
    required Difficulty difficulty,
    TeaserType? teaserType,
  });

  Future<Result<UserStats>> recordSkip({
    required String? package,
    required Difficulty difficulty,
    TeaserType? teaserType,
  });

  Future<Result<UserStats>> consumeUnlockToken();

  Future<Result<UserStats>> grantDailyTokens();

  Stream<List<UnlockRecord>> watchRecentUnlocks({int limit = 50});
}
