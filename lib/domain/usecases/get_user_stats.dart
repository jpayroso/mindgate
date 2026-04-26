import '../entities/user_stats.dart';
import '../repositories/stats_repository.dart';

class WatchUserStats {
  const WatchUserStats(this._repo);
  final StatsRepository _repo;
  Stream<UserStats> call() => _repo.watchStats();
}
