import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/failure.dart';
import '../../core/utils/date_ext.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/badge.dart';
import '../../domain/entities/brain_teaser.dart';
import '../../domain/entities/challenge_session.dart';
import '../../domain/entities/difficulty.dart';
import '../../domain/entities/unlock_record.dart';
import '../../domain/entities/user_stats.dart';
import '../../domain/repositories/stats_repository.dart';
import '../datasources/local/stats_local_ds.dart';
import '../datasources/local/unlocks_local_ds.dart';
import '../datasources/remote/firestore_stats_ds.dart';
import '../models/unlock_record_model.dart';
import '../models/user_stats_model.dart';

/// Hive-first stats repository. Local box is source-of-truth; Firestore is
/// fire-and-forget sync so the app keeps working offline.
class StatsRepositoryImpl implements StatsRepository {
  StatsRepositoryImpl({
    required StatsLocalDataSource local,
    required UnlocksLocalDataSource unlocksLocal,
    required FirestoreStatsDataSource remote,
    required this.uid,
    Uuid? uuid,
  })  : _local = local,
        _unlocksLocal = unlocksLocal,
        _remote = remote,
        _uuid = uuid ?? const Uuid();

  final StatsLocalDataSource _local;
  final UnlocksLocalDataSource _unlocksLocal;
  final FirestoreStatsDataSource _remote;
  final String uid;
  final Uuid _uuid;
  bool _remoteHydrated = false;

  UserStatsModel _readOrSeed() {
    final existing = _local.read();
    if (existing != null && existing.uid == uid) {
      // Best-effort hydrate from Firestore exactly once per session. Safe
      // even when Firestore is unavailable — `hydrateFromRemote` short-
      // circuits to a no-op.
      if (!_remoteHydrated) {
        _remoteHydrated = true;
        unawaited(_hydrateFromRemote(existing));
      }
      return existing;
    }
    final seeded = UserStatsModel(uid: uid);
    unawaited(_local.write(seeded));
    if (!_remoteHydrated) {
      _remoteHydrated = true;
      unawaited(_hydrateFromRemote(seeded));
    }
    return seeded;
  }

  /// Pulls the user's Firestore document once per session and merges it
  /// with the local source of truth. The merge is conflict-safe (see
  /// [UserStatsModel.mergeWith]) so this covers:
  ///
  /// * Re-install of the app on the same device (Hive empty → remote wins).
  /// * Jumping to a new device with the same anonymous UID (remote wins).
  /// * Remote has stale data after a period offline (local counters win).
  Future<void> _hydrateFromRemote(UserStatsModel local) async {
    if (uid.isEmpty || uid == 'local-pending' || !_remote.available) return;
    try {
      final remote = await _remote.read(uid);
      if (remote == null) {
        // First login from this device: seed remote from whatever we have.
        unawaited(_remote.upsert(local));
        return;
      }
      final merged = local.mergeWith(remote);
      await _local.write(merged);
      unawaited(_remote.upsert(merged));
    } catch (e, st) {
      debugPrint('hydrateFromRemote error: $e\n$st');
    }
  }

  @override
  Future<UserStats> currentStats() async => _readOrSeed().toEntity();

  @override
  Stream<UserStats> watchStats() {
    return _local
        .watch()
        .map((m) => (m ?? _readOrSeed()).toEntity())
        .asBroadcastStream();
  }

  @override
  Stream<List<UnlockRecord>> watchRecentUnlocks({int limit = 50}) {
    return _unlocksLocal
        .watchRecent(limit: limit)
        .map((list) => list.map((m) => m.toEntity()).toList(growable: false));
  }

  @override
  Future<Result<UserStats>> recordSuccess({
    required String? package,
    required Duration timeToSolve,
    required Difficulty difficulty,
    required TeaserType teaserType,
    required bool usedToken,
  }) async {
    try {
      final before = _readOrSeed();
      final now = DateTime.now();
      final newStreak = _nextStreak(before, now);
      final xpGain =
          (AppConstants.xpPerChallenge * difficulty.xpMultiplier).round();
      final newXp = before.xp + xpGain;
      final newLevel = UserStats.levelForXp(newXp);

      final typeWins = _typeWins(before);
      typeWins[teaserType] = (typeWins[teaserType] ?? 0) + 1;

      final after = UserStatsModel(
        uid: before.uid,
        currentStreak: newStreak,
        longestStreak:
            newStreak > before.longestStreak ? newStreak : before.longestStreak,
        lastUnlockDateMs: now.millisecondsSinceEpoch,
        totalUnlocks: before.totalUnlocks + 1,
        totalChallengesCompleted: before.totalChallengesCompleted + 1,
        totalChallengesFailed: before.totalChallengesFailed,
        totalSkips: before.totalSkips,
        estimatedMinutesSaved:
            before.estimatedMinutesSaved + AppConstants.minutesSavedPerUnlock,
        unlockTokens: usedToken
            ? (before.unlockTokens - 1).clamp(0, 1 << 30)
            : before.unlockTokens,
        xp: newXp,
        level: newLevel,
        badgeIds: _evaluateBadges(before, newStreak, typeWins),
      );
      await _persist(after);

      if (package != null) {
        final record = UnlockRecordModel(
          id: _uuid.v4(),
          package: package,
          teaserType: teaserType.name,
          outcome: ChallengeOutcome.correct.name,
          timeToSolveMs: timeToSolve.inMilliseconds,
          createdAtMs: now.millisecondsSinceEpoch,
          xpEarned: xpGain,
          usedToken: usedToken,
        );
        await _unlocksLocal.append(record);
        unawaited(_remote.appendUnlock(uid, record));
      }

      return Result.ok(after.toEntity());
    } catch (e, st) {
      debugPrint('recordSuccess error: $e\n$st');
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<UserStats>> recordFailure({
    required Difficulty difficulty,
    TeaserType? teaserType,
  }) async {
    try {
      final before = _readOrSeed();
      final after = UserStatsModel(
        uid: before.uid,
        currentStreak: before.currentStreak,
        longestStreak: before.longestStreak,
        lastUnlockDateMs: before.lastUnlockDateMs,
        totalUnlocks: before.totalUnlocks,
        totalChallengesCompleted: before.totalChallengesCompleted,
        totalChallengesFailed: before.totalChallengesFailed + 1,
        totalSkips: before.totalSkips,
        estimatedMinutesSaved: before.estimatedMinutesSaved,
        unlockTokens: before.unlockTokens,
        xp: before.xp,
        level: before.level,
        badgeIds: before.badgeIds,
      );
      await _persist(after);
      return Result.ok(after.toEntity());
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<UserStats>> recordSkip({
    required String? package,
    required Difficulty difficulty,
    TeaserType? teaserType,
  }) async {
    try {
      final before = _readOrSeed();
      final newXp =
          (before.xp - AppConstants.xpPenaltyOnSkip).clamp(0, 1 << 30);
      final after = UserStatsModel(
        uid: before.uid,
        currentStreak: 0, // skip breaks the streak
        longestStreak: before.longestStreak,
        lastUnlockDateMs: before.lastUnlockDateMs,
        totalUnlocks: before.totalUnlocks + 1,
        totalChallengesCompleted: before.totalChallengesCompleted,
        totalChallengesFailed: before.totalChallengesFailed,
        totalSkips: before.totalSkips + 1,
        estimatedMinutesSaved: before.estimatedMinutesSaved,
        unlockTokens: before.unlockTokens,
        xp: newXp,
        level: UserStats.levelForXp(newXp),
        badgeIds: before.badgeIds,
      );
      await _persist(after);
      if (package != null) {
        final record = UnlockRecordModel(
          id: _uuid.v4(),
          package: package,
          teaserType: (teaserType ?? TeaserType.riddle).name,
          outcome: ChallengeOutcome.skipped.name,
          timeToSolveMs: 0,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          xpEarned: -AppConstants.xpPenaltyOnSkip,
        );
        await _unlocksLocal.append(record);
        unawaited(_remote.appendUnlock(uid, record));
      }
      return Result.ok(after.toEntity());
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<UserStats>> consumeUnlockToken() async {
    try {
      final before = _readOrSeed();
      if (before.unlockTokens <= 0) {
        return const Result.err(
          ValidationFailure('No unlock tokens available'),
        );
      }
      final after = UserStatsModel(
        uid: before.uid,
        currentStreak: before.currentStreak,
        longestStreak: before.longestStreak,
        lastUnlockDateMs: before.lastUnlockDateMs,
        totalUnlocks: before.totalUnlocks + 1,
        totalChallengesCompleted: before.totalChallengesCompleted,
        totalChallengesFailed: before.totalChallengesFailed,
        totalSkips: before.totalSkips,
        estimatedMinutesSaved: before.estimatedMinutesSaved,
        unlockTokens: before.unlockTokens - 1,
        xp: before.xp,
        level: before.level,
        badgeIds: before.badgeIds,
      );
      await _persist(after);
      return Result.ok(after.toEntity());
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<UserStats>> grantDailyTokens() async {
    try {
      final before = _readOrSeed();
      final last = before.lastUnlockDateMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(before.lastUnlockDateMs!);
      final now = DateTime.now();
      if (last != null && last.isSameDay(now)) {
        return Result.ok(before.toEntity());
      }
      final after = UserStatsModel(
        uid: before.uid,
        currentStreak: before.currentStreak,
        longestStreak: before.longestStreak,
        lastUnlockDateMs: before.lastUnlockDateMs,
        totalUnlocks: before.totalUnlocks,
        totalChallengesCompleted: before.totalChallengesCompleted,
        totalChallengesFailed: before.totalChallengesFailed,
        totalSkips: before.totalSkips,
        estimatedMinutesSaved: before.estimatedMinutesSaved,
        unlockTokens:
            (before.unlockTokens + AppConstants.dailyTokenRefill).clamp(0, 99),
        xp: before.xp,
        level: before.level,
        badgeIds: before.badgeIds,
      );
      await _persist(after);
      return Result.ok(after.toEntity());
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  // ---- helpers ----

  int _nextStreak(UserStatsModel before, DateTime now) {
    final last = before.lastUnlockDateMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(before.lastUnlockDateMs!);
    if (last == null) return 1;
    final delta = now.dateOnly.daysBetween(last.dateOnly).abs();
    if (delta == 0) return before.currentStreak == 0 ? 1 : before.currentStreak;
    if (delta == 1) return before.currentStreak + 1;
    return 1; // chain broken
  }

  List<String> _evaluateBadges(
    UserStatsModel before,
    int newStreak,
    Map<TeaserType, int> typeWins,
  ) {
    final earned = before.badgeIds.toSet();
    if (before.totalChallengesCompleted == 0) {
      earned.add('first_unlock');
    }
    if (newStreak >= 3) earned.add('streak_3');
    if (newStreak >= 7) earned.add('streak_7');
    if ((typeWins[TeaserType.math] ?? 0) >= 25) earned.add('math_master');
    if ((typeWins[TeaserType.pattern] ?? 0) >= 25) earned.add('pattern_prodigy');
    if ((typeWins[TeaserType.riddle] ?? 0) >= 25) earned.add('riddle_sage');
    return earned.where((id) => BadgeCatalog.byId(id) != null).toList();
  }

  /// Running tally of wins by teaser type, sourced from the Hive unlocks box.
  Map<TeaserType, int> _typeWins(UserStatsModel _) {
    final tally = <TeaserType, int>{
      TeaserType.pattern: 0,
      TeaserType.math: 0,
      TeaserType.riddle: 0,
    };
    for (final record in _unlocksLocal.readRecent(limit: 10000)) {
      if (record.outcome != ChallengeOutcome.correct.name) continue;
      final t = TeaserType.values.firstWhere(
        (t) => t.name == record.teaserType,
        orElse: () => TeaserType.pattern,
      );
      tally[t] = (tally[t] ?? 0) + 1;
    }
    return tally;
  }

  Future<void> _persist(UserStatsModel after) async {
    await _local.write(after);
    unawaited(_remote.upsert(after));
  }
}
