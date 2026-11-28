import Contacts
import Foundation

/// Contacts permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted,
/// 4 limited (selected contacts only, iOS 18); -1 when Info.plist has no
/// NSContactsUsageDescription.
@objc(GrantContactsBridge)
public final class GrantContactsBridge: NSObject {
  @objc public static func status() -> Int {
    let status = CNContactStore.authorizationStatus(for: .contacts)
    if #available(iOS 18.0, *), status == .limited { return 4 }
    switch status {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSContactsUsageDescription") != nil else {
      done(-1)
      return
    }
    let store = CNContactStore()
    store.requestAccess(for: .contacts) { _, _ in
      withExtendedLifetime(store) { done(status()) }
    }
  }
}
