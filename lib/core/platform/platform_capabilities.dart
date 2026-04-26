import 'dart:io';

/// What "blocking" strategy the current platform supports.
///
/// * [accessibility] — Android's accessibility + overlay + usage-stats stack
///   (full real-time blocking).
/// * [screenTime] — iOS Screen Time / Family Controls framework. The real
///   integration requires entitlements granted by Apple; when the bundle
///   has them the Swift plugin returns `available: true` and we upgrade
///   from simulated mode to native at runtime.
/// * [simulated] — No OS support. The UI still runs the challenge loop
///   (great for demos, development, practice, and iOS without Screen Time
///   entitlements) but cannot actually block other apps system-wide.
enum BlockingMode {
  accessibility,
  screenTime,
  simulated;

  bool get isReal =>
      this == BlockingMode.accessibility || this == BlockingMode.screenTime;

  String get label => switch (this) {
        BlockingMode.accessibility => 'Real-time guard',
        BlockingMode.screenTime => 'Screen Time guard',
        BlockingMode.simulated => 'Practice mode',
      };

  String get description => switch (this) {
        BlockingMode.accessibility =>
          'Full blocker: detects gated apps the moment they open.',
        BlockingMode.screenTime =>
          'Uses Apple Screen Time to request permission and pause gated apps.',
        BlockingMode.simulated =>
          'Demo-only: your challenge loop, streaks, and stats work, but MindGate cannot block other apps.',
      };
}

/// Platform-level snapshot of what the blocker can do right now. Drives
/// routing, onboarding copy, and permissions UX.
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.mode,
    required this.nativePluginAvailable,
    required this.osName,
  });

  final BlockingMode mode;

  /// True when the native plugin for this platform responded successfully
  /// on the last check. `false` for anything that couldn't load the
  /// platform channel (desktop, unsupported versions, missing entitlements).
  final bool nativePluginAvailable;

  final String osName;

  bool get isAndroid => osName == 'android';
  bool get isIos => osName == 'ios';

  static PlatformCapabilities androidAccessibility() => const PlatformCapabilities(
        mode: BlockingMode.accessibility,
        nativePluginAvailable: true,
        osName: 'android',
      );

  static PlatformCapabilities iosScreenTime({required bool available}) =>
      PlatformCapabilities(
        mode: available ? BlockingMode.screenTime : BlockingMode.simulated,
        nativePluginAvailable: available,
        osName: 'ios',
      );

  static PlatformCapabilities simulatedFallback() => PlatformCapabilities(
        mode: BlockingMode.simulated,
        nativePluginAvailable: false,
        osName: _currentOsName(),
      );

  static String _currentOsName() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isWindows) return 'windows';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }
}
