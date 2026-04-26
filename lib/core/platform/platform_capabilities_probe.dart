import 'dart:io';

import 'blocker_channel.dart';
import 'platform_capabilities.dart';
import 'screen_time_channel.dart';

/// Resolves the best [PlatformCapabilities] for the current runtime at
/// startup. Kept out of [PlatformCapabilities] itself so the entity stays
/// pure and testable.
class PlatformCapabilitiesProbe {
  PlatformCapabilitiesProbe({
    BlockerChannel? blocker,
    ScreenTimeChannel? screenTime,
  })  : _blocker = blocker ?? BlockerChannel(),
        _screenTime = screenTime ?? ScreenTimeChannel();

  final BlockerChannel _blocker;
  final ScreenTimeChannel _screenTime;

  Future<PlatformCapabilities> resolve() async {
    if (Platform.isAndroid && _blocker.supportsNativeBlocking) {
      return PlatformCapabilities.androidAccessibility();
    }
    if (Platform.isIOS) {
      final available = await _screenTime.isAvailable();
      return PlatformCapabilities.iosScreenTime(available: available);
    }
    return PlatformCapabilities.simulatedFallback();
  }
}
