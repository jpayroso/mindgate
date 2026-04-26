import '../../core/utils/result.dart';
import '../entities/user_stats.dart';
import '../repositories/stats_repository.dart';

class ConsumeUnlockToken {
  const ConsumeUnlockToken(this._repo);
  final StatsRepository _repo;
  Future<Result<UserStats>> call() => _repo.consumeUnlockToken();
}
