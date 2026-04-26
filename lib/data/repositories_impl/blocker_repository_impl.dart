import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/errors/failure.dart';
import '../../core/platform/blocker_channel.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/blocked_app.dart';
import '../../domain/repositories/blocker_repository.dart';
import '../datasources/local/blocked_apps_local_ds.dart';
import '../models/blocked_app_model.dart';

/// Combines the native platform channel with the local Hive set of
/// known apps. When `supportsNativeBlocking` is false (iOS/desktop) the
/// platform no-ops but the Hive state still updates — that's enough for
/// the UI to feel complete on those platforms.
class BlockerRepositoryImpl implements BlockerRepository {
  BlockerRepositoryImpl({
    required BlockerChannel channel,
    required BlockedAppsLocalDataSource local,
  })  : _channel = channel,
        _local = local;

  final BlockerChannel _channel;
  final BlockedAppsLocalDataSource _local;

  @override
  bool get supportsNativeBlocking => _channel.supportsNativeBlocking;

  @override
  Future<BlockerPermissions> currentPermissions() async {
    if (!supportsNativeBlocking) {
      return const BlockerPermissions(
        accessibility: true,
        overlay: true,
        usageStats: true,
        notifications: true,
      );
    }
    final accessibility = await _channel.isAccessibilityEnabled();
    final overlay = await _channel.isOverlayGranted();
    final usage = await _channel.hasUsageStatsPermission();
    final notification = (await Permission.notification.status).isGranted;
    return BlockerPermissions(
      accessibility: accessibility,
      overlay: overlay,
      usageStats: usage,
      notifications: notification,
    );
  }

  @override
  Future<void> openAccessibilitySettings() =>
      _channel.openAccessibilitySettings();

  @override
  Future<void> requestOverlayPermission() =>
      _channel.requestOverlayPermission();

  @override
  Future<void> openUsageStatsSettings() =>
      _channel.openUsageStatsSettings();

  @override
  Future<void> requestNotificationsPermission() async {
    if (!supportsNativeBlocking) return;
    await Permission.notification.request();
  }

  @override
  Future<Result<void>> startService() async {
    try {
      await _channel.startBlockerService();
      await _syncBlockedSet();
      return const Result.ok(null);
    } catch (e) {
      return Result.err(PlatformFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<void>> stopService() async {
    try {
      await _channel.stopBlockerService();
      return const Result.ok(null);
    } catch (e) {
      return Result.err(PlatformFailure(e.toString(), e));
    }
  }

  @override
  Future<bool> isServiceRunning() => _channel.isServiceRunning();

  @override
  Stream<List<BlockedApp>> watchBlockedApps() {
    return _local
        .watch()
        .map((list) => list.map((m) => m.toEntity()).toList(growable: false));
  }

  @override
  Future<List<BlockedApp>> loadBlockedApps() async {
    return _local.readAll().map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<Result<void>> setBlocked(
    String packageName, {
    required bool blocked,
  }) async {
    try {
      final existing = _local.readAll().firstWhere(
            (a) => a.packageName == packageName,
            orElse: () => BlockedAppModel(
              packageName: packageName,
              displayName: packageName,
            ),
          );
      await _local.upsert(existing.copyWith(isBlocked: blocked));
      await _syncBlockedSet();
      return const Result.ok(null);
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<void>> allowTemporary(
    String packageName,
    Duration duration,
  ) async {
    try {
      await _channel.allowTemporary(packageName, duration);
      return const Result.ok(null);
    } catch (e) {
      return Result.err(PlatformFailure(e.toString(), e));
    }
  }

  @override
  Stream<String> blockedAppOpenedStream() {
    return _channel.blockedAppEvents.map((e) => e.package);
  }

  Future<void> _syncBlockedSet() async {
    try {
      final packages = _local.blockedPackages();
      await _channel.setBlockedPackages(packages);
    } catch (e, st) {
      debugPrint('setBlockedPackages failed: $e\n$st');
    }
  }
}
