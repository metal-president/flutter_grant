import Foundation
import Photos

/// Photo library permission (read and write), called from Dart through
/// FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted,
/// 4 limited (selected photos only); -1 when Info.plist has no
/// NSPhotoLibraryUsageDescription.
@objc(GrantPhotosBridge)
public final class GrantPhotosBridge: NSObject {
  @objc public static func status() -> Int {
    code(PHPhotoLibrary.authorizationStatus(for: .readWrite))
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSPhotoLibraryUsageDescription") != nil else {
      done(-1)
      return
    }
    PHPhotoLibrary.requestAuthorization(for: .readWrite) { done(code($0)) }
  }

  private static func code(_ status: PHAuthorizationStatus) -> Int {
    switch status {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    case .limited: return 4
    @unknown default: return 6
    }
  }
}
