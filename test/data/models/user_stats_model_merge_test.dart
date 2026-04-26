import 'package:flutter_test/flutter_test.dart';
import 'package:mindgate/data/models/user_stats_model.dart';

void main() {
  group('UserStatsModel.mergeWith', () {
    test('takes the larger counter for monotonic fields', () {
      final local = UserStatsModel(
        uid: 'u1',
        currentStreak: 5,
        longestStreak: 7,
        totalUnlocks: 12,
        totalChallengesCompleted: 20,
        totalChallengesFailed: 3,
        totalSkips: 1,
        estimatedMinutesSaved: 45,
        xp: 320,
        level: 3,
      );
      final remote = UserStatsModel(
        uid: 'u1',
        currentStreak: 2,
        longestStreak: 10,
        totalUnlocks: 8,
        totalChallengesCompleted: 15,
        totalChallengesFailed: 4,
        totalSkips: 2,
        estimatedMinutesSaved: 30,
        xp: 410,
        level: 4,
      );

      final merged = local.mergeWith(remote);

      expect(merged.currentStreak, 5);
      expect(merged.longestStreak, 10);
      expect(merged.totalUnlocks, 12);
      expect(merged.totalChallengesCompleted, 20);
      expect(merged.totalChallengesFailed, 4);
      expect(merged.totalSkips, 2);
      expect(merged.estimatedMinutesSaved, 45);
      expect(merged.xp, 410);
      expect(merged.level, 4);
    });

    test('keeps the smaller token budget to prevent re-login abuse', () {
      final local = UserStatsModel(uid: 'u1', unlockTokens: 1);
      final remote = UserStatsModel(uid: 'u1', unlockTokens: 3);
      expect(local.mergeWith(remote).unlockTokens, 1);
      expect(remote.mergeWith(local).unlockTokens, 1);
    });

    test('takes the most recent timestamp and tolerates nulls', () {
      final local = UserStatsModel(
        uid: 'u1',
        lastUnlockDateMs: 1000,
      );
      final remote = UserStatsModel(
        uid: 'u1',
        lastUnlockDateMs: 5000,
      );
      expect(local.mergeWith(remote).lastUnlockDateMs, 5000);

      final withoutTimestamp = UserStatsModel(uid: 'u1');
      expect(
        withoutTimestamp.mergeWith(local).lastUnlockDateMs,
        1000,
      );
      expect(
        local.mergeWith(withoutTimestamp).lastUnlockDateMs,
        1000,
      );
    });

    test('unions badge ids without duplicates', () {
      final local = UserStatsModel(
        uid: 'u1',
        badgeIds: const ['first_unlock', 'streak_3'],
      );
      final remote = UserStatsModel(
        uid: 'u1',
        badgeIds: const ['streak_3', 'level_5'],
      );
      final merged = local.mergeWith(remote);
      expect(
        merged.badgeIds.toSet(),
        {'first_unlock', 'streak_3', 'level_5'},
      );
    });
  });
}
