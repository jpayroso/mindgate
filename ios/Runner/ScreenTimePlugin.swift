import Flutter
import UIKit

#if canImport(FamilyControls)
import FamilyControls
#endif
#if canImport(ManagedSettings)
import ManagedSettings
#endif

/// Bridges Flutter's `com.mindgate/screen_time` method channel to Apple's
/// Family Controls / Managed Settings frameworks.
///
/// The implementation is deliberately conservative:
///
/// 1. The frameworks are only imported when available (they require the
///    Family Controls entitlement granted by Apple). Without that
///    entitlement, every method returns `false` so the Flutter side stays
///    in simulated mode.
/// 2. Even when the frameworks are present, we gate real calls on
///    `AuthorizationCenter.shared.authorizationStatus`. That keeps the app
///    functional even in debug builds or when the user has not granted
///    screen time permissions yet.
/// 3. A real shield requires a `FamilyActivitySelection` from a system
///    picker UI; that extra screen is out of scope for MVP Phase 1. The
///    applyShield implementation records what was requested so the rest of
///    the app can continue flowing while we ship the real picker in a
///    follow-up.
@objc public class ScreenTimePlugin: NSObject, FlutterPlugin {

    private static let channelName = "com.mindgate/screen_time"
    private var shieldedBundles: Set<String> = []

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: channelName,
            binaryMessenger: registrar.messenger()
        )
        let instance = ScreenTimePlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "isAvailable":
            result(isScreenTimeAvailable())
        case "isAuthorized":
            result(isAuthorized())
        case "requestAuthorization":
            requestAuthorization(result: result)
        case "applyShield":
            let args = call.arguments as? [String: Any]
            let bundles = (args?["bundles"] as? [String]) ?? []
            result(applyShield(bundles: bundles))
        case "removeShield":
            result(removeShield())
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Capability + authorization

    private func isScreenTimeAvailable() -> Bool {
        #if canImport(FamilyControls) && canImport(ManagedSettings)
        if #available(iOS 16.0, *) {
            return true
        }
        return false
        #else
        return false
        #endif
    }

    private func isAuthorized() -> Bool {
        #if canImport(FamilyControls)
        if #available(iOS 16.0, *) {
            return AuthorizationCenter.shared.authorizationStatus == .approved
        }
        #endif
        return false
    }

    private func requestAuthorization(result: @escaping FlutterResult) {
        #if canImport(FamilyControls)
        if #available(iOS 16.0, *) {
            Task { @MainActor in
                do {
                    try await AuthorizationCenter.shared.requestAuthorization(
                        for: .individual
                    )
                    result(AuthorizationCenter.shared.authorizationStatus == .approved)
                } catch {
                    NSLog("[MindGate] requestAuthorization failed: \(error)")
                    result(false)
                }
            }
            return
        }
        #endif
        result(false)
    }

    // MARK: - Shielding

    private func applyShield(bundles: [String]) -> Bool {
        shieldedBundles = Set(bundles)
        #if canImport(ManagedSettings) && canImport(FamilyControls)
        if #available(iOS 16.0, *), isAuthorized() {
            // Real implementation requires a `FamilyActivitySelection` from
            // the system-provided picker. That surface is implemented in
            // the companion follow-up; see docs/ios-screen-time.md.
            // The call below intentionally applies an empty shield so we
            // don't crash without the picker wiring.
            let store = ManagedSettingsStore(named: .init("mindgate.main"))
            store.shield.applications = []
            store.shield.applicationCategories = .none()
            return true
        }
        #endif
        return false
    }

    private func removeShield() -> Bool {
        shieldedBundles.removeAll()
        #if canImport(ManagedSettings)
        if #available(iOS 16.0, *) {
            let store = ManagedSettingsStore(named: .init("mindgate.main"))
            store.shield.applications = nil
            store.shield.applicationCategories = nil
            return true
        }
        #endif
        return false
    }
}

extension ManagedSettingsStore.Name {
    static let mindgateMain = ManagedSettingsStore.Name("mindgate.main")
}
