import Foundation
import Speech

/// Speech recognition permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSSpeechRecognitionUsageDescription.
/// Service codes: 0 available now, 1 not available now (for example
/// offline), 2 no recognizer for the current language.
@objc(GrantSpeechBridge)
public final class GrantSpeechBridge: NSObject {
  @objc public static func status() -> Int {
    switch SFSpeechRecognizer.authorizationStatus() {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSSpeechRecognitionUsageDescription") != nil
    else {
      done(-1)
      return
    }
    SFSpeechRecognizer.requestAuthorization { _ in done(status()) }
  }

  @objc public static func serviceStatus() -> Int {
    guard let recognizer = SFSpeechRecognizer() else { return 2 }
    return recognizer.isAvailable ? 0 : 1
  }
}
