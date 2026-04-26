import '../../domain/entities/user_stats.dart';

/// JSON-friendly projection of [UserStats] used for Firestore + Hive.
class UserStatsModel {
  const UserStatsModel({
    required this.uid,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastUnlockDateMs,
    this.totalUnlocks = 0,
    this.totalChallengesCompleted = 0,
    this.totalChallengesFailed = 0,
    this.totalSkips = 0,
    this.estimatedMinutesSaved = 0,
    this.unlockTokens = 3,
    this.xp = 0,
    this.level = 1,
    this.badgeIds = const [],
  });

  final String uid;
  final int currentStreak;
  final int longestStreak;
  final int? lastUnlockDateMs;
  final int totalUnlocks;
  final int totalChallengesCompleted;
  final int totalChallengesFailed;
  final int totalSkips;
  final int estimatedMinutesSaved;
  final int unlockTokens;
  final int xp;
  final int level;
  final List<String> badgeIds;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        if (lastUnlockDateMs != null) 'lastUnlockDateMs': lastUnlockDateMs,
        'totalUnlocks': totalUnlocks,
        'totalChallengesCompleted': totalChallengesCompleted,
        'totalChallengesFailed': totalChallengesFailed,
        'totalSkips': totalSkips,
        'estimatedMinutesSaved': estimatedMinutesSaved,
        'unlockTokens': unlockTokens,
        'xp': xp,
        'level': level,
        'badgeIds': badgeIds,
      };

  factory UserStatsModel.fromJson(Map<String, dynamic> json) {
    return UserStatsModel(
      uid: json['uid'] as String? ?? '',
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      lastUnlockDateMs: (json['lastUnlockDateMs'] as num?)?.toInt(),
      totalUnlocks: (json['totalUnlocks'] as num?)?.toInt() ?? 0,
      totalChallengesCompleted:
          (json['totalChallengesCompleted'] as num?)?.toInt() ?? 0,
      totalChallengesFailed:
          (json['totalChallengesFailed'] as num?)?.toInt() ?? 0,
      totalSkips: (json['totalSkips'] as num?)?.toInt() ?? 0,
      estimatedMinutesSaved:
          (json['estimatedMinutesSaved'] as num?)?.toInt() ?? 0,
      unlockTokens: (json['unlockTokens'] as num?)?.toInt() ?? 3,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      badgeIds: (json['badgeIds'] as List?)?.cast<String>() ?? const [],
    );
  }

  factory UserStatsModel.fromEntity(UserStats stats) => UserStatsModel(
        uid: stats.uid,
        currentStreak: stats.currentStreak,
        longestStreak: stats.longestStreak,
        lastUnlockDateMs: stats.lastUnlockDate?.millisecondsSinceEpoch,
        totalUnlocks: stats.totalUnlocks,
        totalChallengesCompleted: stats.totalChallengesCompleted,
        totalChallengesFailed: stats.totalChallengesFailed,
        totalSkips: stats.totalSkips,
        estimatedMinutesSaved: stats.estimatedMinutesSaved,
        unlockTokens: stats.unlockTokens,
        xp: stats.xp,
        level: stats.level,
        badgeIds: stats.badgeIds,
      );

  UserStats toEntity() => UserStats(
        uid: uid,
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        lastUnlockDate: lastUnlockDateMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(lastUnlockDateMs!),
        totalUnlocks: totalUnlocks,
        totalChallengesCompleted: totalChallengesCompleted,
        totalChallengesFailed: totalChallengesFailed,
        totalSkips: totalSkips,
        estimatedMinutesSaved: estimatedMinutesSaved,
        unlockTokens: unlockTokens,
        xp: xp,
        level: level,
        badgeIds: badgeIds,
      );

  /// Conflict-safe merge: treat every counter as monotonic and every
  /// timestamp as "most recent wins". This is the right move when a user
  /// reinstalls the app or signs in on a second device — we never want to
  /// wipe progress locally *or* remotely.
  ///
  /// `currentStreak` is the one tricky field: it's the only counter that
  /// can legitimately decrease (after a skip). We keep the larger value to
  /// avoid clobbering a hard-earned streak just because the other side
  /// hasn't synced yet. A broken streak will propagate naturally on the
  /// next successful challenge via [StatsRepositoryImpl.recordSkip].
  UserStatsModel mergeWith(UserStatsModel other) {
    int max(int a, int b) => a > b ? a : b;
    final mergedBadges = <String>{...badgeIds, ...other.badgeIds};
    return UserStatsModel(
      uid: uid,
      currentStreak: max(currentStreak, other.currentStreak),
      longestStreak: max(longestStreak, other.longestStreak),
      lastUnlockDateMs: _maxOrNull(lastUnlockDateMs, other.lastUnlockDateMs),
      totalUnlocks: max(totalUnlocks, other.totalUnlocks),
      totalChallengesCompleted:
          max(totalChallengesCompleted, other.totalChallengesCompleted),
      totalChallengesFailed:
          max(totalChallengesFailed, other.totalChallengesFailed),
      totalSkips: max(totalSkips, other.totalSkips),
      estimatedMinutesSaved:
          max(estimatedMinutesSaved, other.estimatedMinutesSaved),
      // Tokens are a budget, not a counter — take the smaller balance so we
      // don't accidentally hand out free skips on re-login.
      unlockTokens: unlockTokens < other.unlockTokens
          ? unlockTokens
          : other.unlockTokens,
      xp: max(xp, other.xp),
      level: max(level, other.level),
      badgeIds: mergedBadges.toList(growable: false),
    );
  }

  static int? _maxOrNull(int? a, int? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a > b ? a : b;
  }
}
