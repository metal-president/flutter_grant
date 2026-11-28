import Foundation
import UserNotifications

/// Notification permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted (also ephemeral, for App
/// Clips), 2 denied, 5 provisional; -2 when the request failed.
/// Request options: 1 alert, 2 badge, 4 sound, 8 provisional.
@objc(GrantNotificationsBridge)
public final class GrantNotificationsBridge: NSObject {
  @objc public static func status(_ done: @convention(c) (Int) -> Void) {
    UNUserNotificationCenter.current().getNotificationSettings { done(code($0.authorizationStatus)) }
  }

  @objc public static func request(_ options: Int, done: @convention(c) (Int) -> Void) {
    var authorization: UNAuthorizationOptions = []
    if options & 1 != 0 { authorization.insert(.alert) }
    if options & 2 != 0 { authorization.insert(.badge) }
    if options & 4 != 0 { authorization.insert(.sound) }
    if options & 8 != 0 { authorization.insert(.provisional) }
    UNUserNotificationCenter.current().requestAuthorization(options: authorization) { _, error in
      if error != nil { return done(-2) }
      status(done)
    }
  }

  private static func code(_ status: UNAuthorizationStatus) -> Int {
    switch status {
    case .notDetermined: return 0
    case .authorized, .ephemeral: return 1
    case .denied: return 2
    case .provisional: return 5
    @unknown default: return 6
    }
  }
}
