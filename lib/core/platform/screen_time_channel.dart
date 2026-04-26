import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Thin wrapper around the iOS-only `com.mindgate/screen_time` method
/// channel.
///
/// The iOS plugin exposes a trio of methods:
///
/// * `isAvailable` — true only if the app is signed with Family Controls
///   entitlements and the current OS version supports `ManagedSettings`.
/// * `requestAuthorization` — triggers the system Screen Time consent sheet.
/// * `applyShield` / `removeShield` — apply a `ShieldConfiguration` over a
///   selection of apps (stubbed server-side; the real implementation uses
///   `FamilyActivitySelection`).
///
/// When the plugin is absent (most common case: no entitlements granted)
/// every method short-circuits to a safe default and the app degrades to
/// simulated mode without crashing.
class ScreenTimeChannel {
  ScreenTimeChannel({MethodChannel? channel})
      : _channel =
            channel ?? const MethodChannel('com.mindgate/screen_time');

  final MethodChannel _channel;

  bool get _isIos => Platform.isIOS;

  Future<bool> isAvailable() async {
    if (!_isIos) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> isAuthorized() async {
    if (!_isIos) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isAuthorized');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestAuthorization() async {
    if (!_isIos) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('requestAuthorization');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Apply a shield to the given bundle identifiers.  Returns `true` when
  /// the native plugin reported success, `false` if unavailable.
  Future<bool> applyShield(List<String> bundleIdentifiers) async {
    if (!_isIos) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'applyShield',
        <String, dynamic>{'bundles': bundleIdentifiers},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> removeShield() async {
    if (!_isIos) return false;
    try {
      final result = await _channel.invokeMethod<bool>('removeShield');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
