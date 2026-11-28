import Foundation
import Intents

/// Siri permission, called from Dart through FFIgen bindings.
///
/// The app needs the Siri capability: without it, SiriKit ends the app on
/// the first call, and no code can catch that. So the bridge first reads the
/// app's entitlements and reports -4 when the Siri one is missing. If they
/// cannot be read, it calls SiriKit as is.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSSiriUsageDescription; -4 when the app lacks
/// the Siri capability.
@objc(GrantSiriBridge)
public final class GrantSiriBridge: NSObject {
  @objc public static func status() -> Int {
    guard hasCapability else { return -4 }
    switch INPreferences.siriAuthorizationStatus() {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  /// False only when the entitlements were read and lack Siri.
  private static let hasCapability: Bool = {
    guard let entitlements = GrantSiriEntitlements.read() else { return true }
    return entitlements["com.apple.developer.siri"] as? Bool == true
  }()

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSSiriUsageDescription") != nil else {
      done(-1)
      return
    }
    guard hasCapability else { return done(-4) }
    INPreferences.requestSiriAuthorization { _ in done(status()) }
  }
}
