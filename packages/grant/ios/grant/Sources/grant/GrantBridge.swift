import Foundation
import UIKit

/// Opening the app's page in the Settings app, called from Dart through
/// FFIgen bindings.
@objc(GrantBridge)
public final class GrantBridge: NSObject {
  /// Opens the app's page in the Settings app and calls `done` with 1 if it
  /// opened, 0 if not.
  @objc public static func openAppSettings(_ done: @convention(c) (Int) -> Void) {
    DispatchQueue.main.async {
      guard let url = URL(string: UIApplication.openSettingsURLString) else {
        done(0)
        return
      }
      UIApplication.shared.open(url, options: [:]) { opened in done(opened ? 1 : 0) }
    }
  }
}
