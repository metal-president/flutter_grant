import Foundation
import MediaPlayer

/// Media library permission (the Music library), called from Dart through
/// FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSAppleMusicUsageDescription.
@objc(GrantMediaLibraryBridge)
public final class GrantMediaLibraryBridge: NSObject {
  @objc public static func status() -> Int {
    switch MPMediaLibrary.authorizationStatus() {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSAppleMusicUsageDescription") != nil else {
      done(-1)
      return
    }
    MPMediaLibrary.requestAuthorization { _ in done(status()) }
  }
}
