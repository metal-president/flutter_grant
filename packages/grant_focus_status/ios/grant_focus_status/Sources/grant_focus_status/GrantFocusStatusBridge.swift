import Foundation
import Intents

/// Focus status permission (whether the user has a Focus on), called from
/// Dart through FFIgen bindings. The app needs the Communication
/// Notifications capability: the bridge first reads the app's entitlements
/// and reports -4 when that one is missing. If they cannot be read, it calls
/// the Focus status center as is.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSFocusStatusUsageDescription; -4 when the app
/// lacks the Communication Notifications capability.
@objc(GrantFocusStatusBridge)
public final class GrantFocusStatusBridge: NSObject {
  @objc public static func status() -> Int {
    guard hasCapability else { return -4 }
    switch INFocusStatusCenter.default.authorizationStatus {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  /// False only when the entitlements were read and lack Communication
  /// Notifications.
  private static let hasCapability = GrantEntitlements.allows(
    "com.apple.developer.usernotifications.communication")

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSFocusStatusUsageDescription") != nil else {
      done(-1)
      return
    }
    guard hasCapability else { return done(-4) }
    INFocusStatusCenter.default.requestAuthorization { _ in done(status()) }
  }
}
