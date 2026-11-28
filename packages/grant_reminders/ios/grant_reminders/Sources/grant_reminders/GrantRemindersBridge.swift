import EventKit
import Foundation

/// Reminders permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted (full access), 2 denied,
/// 3 restricted, 4 limited (not used for reminders); -1 when Info.plist
/// has no NSRemindersFullAccessUsageDescription (iOS 17 and later) or
/// NSRemindersUsageDescription (earlier).
@objc(GrantRemindersBridge)
public final class GrantRemindersBridge: NSObject {
  @objc public static func status() -> Int {
    // Raw values: 3 is full access (authorized before iOS 17), 4 write-only.
    switch EKEventStore.authorizationStatus(for: .reminder).rawValue {
    case 0: return 0
    case 1: return 3
    case 2: return 2
    case 3: return 1
    case 4: return 4
    default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    let store = EKEventStore()
    if #available(iOS 17.0, *) {
      guard has("NSRemindersFullAccessUsageDescription") else { return done(-1) }
      store.requestFullAccessToReminders { _, _ in withExtendedLifetime(store) { done(status()) } }
    } else {
      guard has("NSRemindersUsageDescription") else { return done(-1) }
      store.requestAccess(to: .reminder) { _, _ in withExtendedLifetime(store) { done(status()) } }
    }
  }

  private static func has(_ key: String) -> Bool {
    Bundle.main.object(forInfoDictionaryKey: key) != nil
  }
}
