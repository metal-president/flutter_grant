import Foundation
import Photos
import PhotosUI
import UIKit

/// Photo library permission (read and write), called from Dart through
/// FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted,
/// 4 limited (selected photos only); -1 when Info.plist has no
/// NSPhotoLibraryUsageDescription.
@objc(GrantPhotosBridge)
public final class GrantPhotosBridge: NSObject {
  /// The add-only status (saving photos without reading the library).
  @objc public static func statusAdd() -> Int {
    addCode(PHPhotoLibrary.authorizationStatus(for: .addOnly))
  }

  /// Asks for add-only access; -1 when Info.plist has no
  /// NSPhotoLibraryAddUsageDescription.
  @objc public static func requestAdd(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSPhotoLibraryAddUsageDescription") != nil
    else {
      done(-1)
      return
    }
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { done(addCode($0)) }
  }

  private static func addCode(_ status: PHAuthorizationStatus) -> Int {
    switch status {
    case .notDetermined: return 0
    case .authorized, .limited: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  /// Shows the picker where the user changes which photos the app can see
  /// (only while access is limited) and calls `done` with the status code
  /// once it closes; -2 when there is no window to show it from.
  @objc public static func presentLimitedPicker(_ done: @convention(c) (Int) -> Void) {
    DispatchQueue.main.async {
      guard let controller = topViewController() else { return done(-2) }
      PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: controller) { _ in
        done(status())
      }
    }
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window =
      scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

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
