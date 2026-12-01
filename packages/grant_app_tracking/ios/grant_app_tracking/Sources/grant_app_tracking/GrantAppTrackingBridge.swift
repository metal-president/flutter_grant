import AppTrackingTransparency
import Foundation

/// App Tracking Transparency permission, called from Dart through FFIgen
/// bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSUserTrackingUsageDescription. iOS shows the
/// dialog only while the app is active. In the EU, iOS 27.2 and later show
/// the optional NSUserTrackingMarkdownUsageDescription instead, if present.
@objc(GrantAppTrackingBridge)
public final class GrantAppTrackingBridge: NSObject {
  @objc public static func status() -> Int {
    switch ATTrackingManager.trackingAuthorizationStatus {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") != nil else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      ATTrackingManager.requestTrackingAuthorization { _ in done(status()) }
    }
  }
}
