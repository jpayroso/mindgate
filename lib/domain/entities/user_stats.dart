import 'package:equatable/equatable.dart';

/// Canonical shape of a user's gamification profile. Mirrors the
/// `users/{uid}` Firestore document and the `stats` Hive box.
class UserStats extends Equatable {
  const UserStats({
    required this.uid,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastUnlockDate,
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
  final DateTime? lastUnlockDate;
  final int totalUnlocks;
  final int totalChallengesCompleted;
  final int totalChallengesFailed;
  final int totalSkips;
  final int estimatedMinutesSaved;
  final int unlockTokens;
  final int xp;
  final int level;
  final List<String> badgeIds;

  double get levelProgress {
    final current = xpForLevel(level);
    final next = xpForLevel(level + 1);
    if (next == current) return 1.0;
    final pct = (xp - current) / (next - current);
    return pct.clamp(0.0, 1.0);
  }

  int get xpToNextLevel => (xpForLevel(level + 1) - xp).clamp(0, 1 << 30);

  /// XP curve: quadratic so levels get meaningfully harder without
  /// feeling punitive in the first 10 levels.
  static int xpForLevel(int level) {
    if (level <= 1) return 0;
    return (50 * (level - 1) * (level - 1)).toInt();
  }

  static int levelForXp(int xp) {
    var lvl = 1;
    while (xpForLevel(lvl + 1) <= xp) {
      lvl += 1;
      if (lvl > 999) break;
    }
    return lvl;
  }

  UserStats copyWith({
    String? uid,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastUnlockDate,
    bool clearLastUnlockDate = false,
    int? totalUnlocks,
    int? totalChallengesCompleted,
    int? totalChallengesFailed,
    int? totalSkips,
    int? estimatedMinutesSaved,
    int? unlockTokens,
    int? xp,
    int? level,
    List<String>? badgeIds,
  }) {
    return UserStats(
      uid: uid ?? this.uid,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastUnlockDate:
          clearLastUnlockDate ? null : (lastUnlockDate ?? this.lastUnlockDate),
      totalUnlocks: totalUnlocks ?? this.totalUnlocks,
      totalChallengesCompleted:
          totalChallengesCompleted ?? this.totalChallengesCompleted,
      totalChallengesFailed:
          totalChallengesFailed ?? this.totalChallengesFailed,
      totalSkips: totalSkips ?? this.totalSkips,
      estimatedMinutesSaved:
          estimatedMinutesSaved ?? this.estimatedMinutesSaved,
      unlockTokens: unlockTokens ?? this.unlockTokens,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      badgeIds: badgeIds ?? this.badgeIds,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        currentStreak,
        longestStreak,
        lastUnlockDate,
        totalUnlocks,
        totalChallengesCompleted,
        totalChallengesFailed,
        totalSkips,
        estimatedMinutesSaved,
        unlockTokens,
        xp,
        level,
        badgeIds,
      ];
}
