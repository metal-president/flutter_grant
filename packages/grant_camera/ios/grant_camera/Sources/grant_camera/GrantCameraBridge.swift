import AVFoundation
import Foundation

/// Camera permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSCameraUsageDescription.
@objc(GrantCameraBridge)
public final class GrantCameraBridge: NSObject {
  @objc public static func status() -> Int {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil else {
      done(-1)
      return
    }
    AVCaptureDevice.requestAccess(for: .video) { _ in done(status()) }
  }
}
