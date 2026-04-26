import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../constants/app_constants.dart';

/// Event pushed by the native blocker when a gated app reaches the
/// foreground. The Flutter side reacts by routing to the challenge screen.
class BlockedAppEvent {
  const BlockedAppEvent({required this.package, required this.timestamp});
  final String package;
  final DateTime timestamp;

  factory BlockedAppEvent.fromMap(Map<Object?, Object?> map) {
    return BlockedAppEvent(
      package: (map['package'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

/// Thin wrapper around the Android MethodChannel + EventChannel implemented
/// by `BlockerPlugin.kt`. On iOS, all methods return sensible no-op
/// defaults and the event stream is empty — the UI/UX paths stay identical.
class BlockerChannel {
  BlockerChannel({
    MethodChannel? method,
    EventChannel? events,
  })  : _method = method ?? const MethodChannel(AppConstants.methodChannel),
        _events = events ?? const EventChannel(AppConstants.eventChannel);

  final MethodChannel _method;
  final EventChannel _events;

  bool get supportsNativeBlocking => Platform.isAndroid;

  // ---- permissions / status ----

  Future<bool> isAccessibilityEnabled() =>
      _invoke<bool>('isAccessibilityEnabled', defaultValue: false);

  Future<void> openAccessibilitySettings() =>
      _invokeVoid('openAccessibilitySettings');

  Future<bool> isOverlayGranted() =>
      _invoke<bool>('isOverlayGranted', defaultValue: false);

  Future<void> requestOverlayPermission() =>
      _invokeVoid('requestOverlayPermission');

  Future<bool> hasUsageStatsPermission() =>
      _invoke<bool>('hasUsageStatsPermission', defaultValue: false);

  Future<void> openUsageStatsSettings() =>
      _invokeVoid('openUsageStatsSettings');

  // ---- service control ----

  Future<void> startBlockerService() => _invokeVoid('startService');
  Future<void> stopBlockerService() => _invokeVoid('stopService');

  Future<bool> isServiceRunning() =>
      _invoke<bool>('isServiceRunning', defaultValue: false);

  // ---- blocking set + grace windows ----

  Future<void> setBlockedPackages(List<String> packages) => _invokeVoid(
        'setBlockedPackages',
        args: <String, dynamic>{'packages': packages},
      );

  Future<void> allowTemporary(String package, Duration duration) => _invokeVoid(
        'allowTemporary',
        args: <String, dynamic>{
          'package': package,
          'seconds': duration.inSeconds,
        },
      );

  Future<void> revokeAllTemporary() => _invokeVoid('revokeAllTemporary');

  // ---- events ----

  Stream<BlockedAppEvent> get blockedAppEvents {
    if (!supportsNativeBlocking) return const Stream.empty();
    return _events
        .receiveBroadcastStream()
        .map((dynamic payload) {
          if (payload is Map) {
            return BlockedAppEvent.fromMap(payload.cast<Object?, Object?>());
          }
          return null;
        })
        .where((event) => event != null)
        .cast<BlockedAppEvent>();
  }

  // ---- internals ----

  Future<T> _invoke<T>(
    String method, {
    Map<String, dynamic>? args,
    required T defaultValue,
  }) async {
    if (!supportsNativeBlocking) return defaultValue;
    try {
      final result = await _method.invokeMethod<T>(method, args);
      return result ?? defaultValue;
    } on MissingPluginException {
      return defaultValue;
    } on PlatformException {
      return defaultValue;
    }
  }

  Future<void> _invokeVoid(String method, {Map<String, dynamic>? args}) async {
    if (!supportsNativeBlocking) return;
    try {
      await _method.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Ignore — lets the UI continue gracefully when native isn't wired yet.
    } on PlatformException {
      // Surfaced via higher-level failure types by the repository layer.
    }
  }
}
