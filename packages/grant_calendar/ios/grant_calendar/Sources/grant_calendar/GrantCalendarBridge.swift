import EventKit
import Foundation

/// Calendar permission (events), called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted (full access), 2 denied,
/// 3 restricted, 4 limited (write-only access, iOS 17); -1 when Info.plist
/// has no NSCalendarsFullAccessUsageDescription (iOS 17 and later) or
/// NSCalendarsUsageDescription (earlier).
@objc(GrantCalendarBridge)
public final class GrantCalendarBridge: NSObject {
  /// The write-only status: granted with write-only or full access.
  @objc public static func statusWrite() -> Int {
    switch EKEventStore.authorizationStatus(for: .event).rawValue {
    case 0: return 0
    case 1: return 3
    case 2: return 2
    case 3, 4: return 1
    default: return 6
    }
  }

  /// Asks for write-only access (iOS 17 and later; calendar access before
  /// that). -1 when Info.plist has no NSCalendarsWriteOnlyAccessUsageDescription
  /// (iOS 17 and later) or NSCalendarsUsageDescription (earlier).
  @objc public static func requestWrite(_ done: @convention(c) (Int) -> Void) {
    let store = EKEventStore()
    if #available(iOS 17.0, *) {
      guard has("NSCalendarsWriteOnlyAccessUsageDescription") else { return done(-1) }
      store.requestWriteOnlyAccessToEvents { _, _ in
        withExtendedLifetime(store) { done(statusWrite()) }
      }
    } else {
      guard has("NSCalendarsUsageDescription") else { return done(-1) }
      store.requestAccess(to: .event) { _, _ in
        withExtendedLifetime(store) { done(statusWrite()) }
      }
    }
  }

  @objc public static func status() -> Int {
    // Raw values: 3 is full access (authorized before iOS 17), 4 write-only.
    switch EKEventStore.authorizationStatus(for: .event).rawValue {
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
      guard has("NSCalendarsFullAccessUsageDescription") else { return done(-1) }
      store.requestFullAccessToEvents { _, _ in withExtendedLifetime(store) { done(status()) } }
    } else {
      guard has("NSCalendarsUsageDescription") else { return done(-1) }
      store.requestAccess(to: .event) { _, _ in withExtendedLifetime(store) { done(status()) } }
    }
  }

  private static func has(_ key: String) -> Bool {
    Bundle.main.object(forInfoDictionaryKey: key) != nil
  }
}
