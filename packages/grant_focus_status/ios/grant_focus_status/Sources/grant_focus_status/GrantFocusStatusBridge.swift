import Foundation
import Intents

/// Focus status permission (whether the user has a Focus on), called from
/// Dart through FFIgen bindings. The app needs the Communication
/// Notifications capability.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSFocusStatusUsageDescription.
@objc(GrantFocusStatusBridge)
public final class GrantFocusStatusBridge: NSObject {
  @objc public static func status() -> Int {
    switch INFocusStatusCenter.default.authorizationStatus {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSFocusStatusUsageDescription") != nil else {
      done(-1)
      return
    }
    INFocusStatusCenter.default.requestAuthorization { _ in done(status()) }
  }
}
