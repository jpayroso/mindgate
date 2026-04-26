import '../../core/utils/result.dart';
import '../entities/blocked_app.dart';

/// Status snapshot of every permission the Android blocker needs.
class BlockerPermissions {
  const BlockerPermissions({
    required this.accessibility,
    required this.overlay,
    required this.usageStats,
    required this.notifications,
  });

  final bool accessibility;
  final bool overlay;
  final bool usageStats;
  final bool notifications;

  bool get allGranted =>
      accessibility && overlay && usageStats && notifications;

  BlockerPermissions copyWith({
    bool? accessibility,
    bool? overlay,
    bool? usageStats,
    bool? notifications,
  }) =>
      BlockerPermissions(
        accessibility: accessibility ?? this.accessibility,
        overlay: overlay ?? this.overlay,
        usageStats: usageStats ?? this.usageStats,
        notifications: notifications ?? this.notifications,
      );

  static const empty = BlockerPermissions(
    accessibility: false,
    overlay: false,
    usageStats: false,
    notifications: false,
  );
}

abstract class BlockerRepository {
  bool get supportsNativeBlocking;

  Future<BlockerPermissions> currentPermissions();
  Future<void> openAccessibilitySettings();
  Future<void> requestOverlayPermission();
  Future<void> openUsageStatsSettings();
  Future<void> requestNotificationsPermission();

  Future<Result<void>> startService();
  Future<Result<void>> stopService();
  Future<bool> isServiceRunning();

  Stream<List<BlockedApp>> watchBlockedApps();
  Future<List<BlockedApp>> loadBlockedApps();
  Future<Result<void>> setBlocked(String packageName, {required bool blocked});

  /// Grant a grace window so the native service doesn't block the
  /// freshly-unlocked app again for [duration].
  Future<Result<void>> allowTemporary(String packageName, Duration duration);

  Stream<String> blockedAppOpenedStream();
}
