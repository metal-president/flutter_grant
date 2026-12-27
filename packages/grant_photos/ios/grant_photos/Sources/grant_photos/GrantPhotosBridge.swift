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
    withTopViewController { controller in
      guard let controller = controller else { return done(-2) }
      let finished = Flag()
      PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: controller) { _ in
        // iOS calls this before the picker has closed when the user taps a
        // button of it, so wait for that too.
        withTopViewController { _ in
          // `done` must be called only once. iOS does not document that it
          // calls this handler only once.
          guard !finished.value else { return }
          finished.value = true
          done(status())
        }
      }
    }
  }

  /// Calls `action` on the main queue with the view controller on top, once
  /// none is closing: iOS shows nothing from one that is closing, without
  /// reporting it.
  private static func withTopViewController(
    after delay: TimeInterval = 0, _ action: @escaping (UIViewController?) -> Void
  ) {
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
      var top = rootViewController()
      var closing = false
      while let presented = top?.presentedViewController {
        top = presented
        closing = closing || presented.isBeingDismissed
      }
      if closing {
        withTopViewController(after: 0.05, action)
      } else {
        action(top)
      }
    }
  }

  private static func rootViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window =
      scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
    return window?.rootViewController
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

  /// A flag that only the main queue reads and writes.
  private final class Flag {
    var value = false
  }
}
