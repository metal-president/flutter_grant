import CoreMotion
import Foundation

/// Motion and fitness permission (activity detection), called from Dart
/// through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted,
/// 6 unsupported (no activity detection on the device); -1 when Info.plist
/// has no NSMotionUsageDescription. Service codes: 0 available, 2 not
/// available.
@objc(GrantMotionBridge)
public final class GrantMotionBridge: NSObject {
  private static var managers: [CMMotionActivityManager] = []

  @objc public static func status() -> Int {
    switch CMMotionActivityManager.authorizationStatus() {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSMotionUsageDescription") != nil else {
      done(-1)
      return
    }
    guard CMMotionActivityManager.isActivityAvailable() else {
      done(6)
      return
    }
    // Querying activity history shows the dialog.
    DispatchQueue.main.async {
      let manager = CMMotionActivityManager()
      managers.append(manager)
      let now = Date()
      manager.queryActivityStarting(from: now.addingTimeInterval(-60), to: now, to: .main) {
        _, _ in
        managers.removeAll { $0 === manager }
        done(status())
      }
    }
  }

  @objc public static func serviceStatus() -> Int {
    CMMotionActivityManager.isActivityAvailable() ? 0 : 2
  }
}
