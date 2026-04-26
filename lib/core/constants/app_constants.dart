/// Central location for magic numbers & strings so they're easy to tune.
class AppConstants {
  const AppConstants._();

  // Challenge
  static const Duration minChallengeTime = Duration(seconds: 5);
  static const Duration maxChallengeTime = Duration(seconds: 10);
  static const Duration defaultChallengeTime = Duration(seconds: 10);
  static const Duration feedbackPulse = Duration(milliseconds: 250);

  // Unlock grace window (user has this much time in the blocked app before
  // the accessibility service blocks again).
  static const Duration unlockGrace = Duration(seconds: 60);

  /// Assumed minutes of scrolling prevented per successful challenge.
  /// Used for the "time saved from scrolling" stat.
  static const int minutesSavedPerUnlock = 7;

  // Streak
  static const Duration streakWindow = Duration(hours: 36);

  // Tokens
  static const int startingUnlockTokens = 3;
  static const int dailyTokenRefill = 1;

  // Gamification
  static const int xpPerChallenge = 20;
  static const int xpPenaltyOnSkip = 10;
  static const int xpBonusPerfectStreakDay = 50;

  // Channels
  static const String methodChannel = 'com.mindgate/blocker';
  static const String eventChannel = 'com.mindgate/blocker/events';

  // Hive box names
  static const String boxSettings = 'mindgate.settings';
  static const String boxStats = 'mindgate.stats';
  static const String boxBlockedApps = 'mindgate.blocked_apps';
  static const String boxTokens = 'mindgate.tokens';
  static const String boxUnlocks = 'mindgate.unlocks';

  // Shared preferences keys
  static const String prefsOnboardingDone = 'onboarding_done';
  static const String prefsPermissionsAcked = 'permissions_acked';
  static const String prefsDifficulty = 'difficulty';
  static const String prefsAdaptiveDifficulty = 'adaptive_difficulty';
  static const String prefsRecentOutcomes = 'recent_outcomes';

  // Adaptive difficulty window — number of recent resolved challenges
  // that feed into the auto-tune decision.
  static const int adaptiveWindow = 8;
  static const double adaptivePromoteThreshold = 0.75;
  static const double adaptiveDemoteThreshold = 0.35;

  // Routing
  static const String challengePackageParam = 'pkg';
}
