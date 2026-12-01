import AppTrackingTransparency
import Foundation

/// App Tracking Transparency permission, called from Dart through FFIgen
/// bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSUserTrackingUsageDescription. iOS shows the
/// dialog only while the app is active. In the EU, iOS 27.2 and later show
/// the optional NSUserTrackingMarkdownUsageDescription instead, if present.
@objc(GrantAppTrackingBridge)
public final class GrantAppTrackingBridge: NSObject {
  @objc public static func status() -> Int {
    switch ATTrackingManager.trackingAuthorizationStatus {
    case .notDetermined: return 0
    case .authorized: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    guard hasUsageDescription() else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      ATTrackingManager.requestTrackingAuthorization { _ in done(status()) }
    }
  }

  /// Asks with the prompt of iOS 27.2 and later, which the EU shows as a
  /// full-page sheet with the text of the optional
  /// NSUserTrackingMarkdownUsageDescription. `options`: 1 prefers the sheet
  /// in the whole EU, 2 adds the Additional Information button.
  ///
  /// Calls `done` with 100 plus the status code when iOS has that prompt,
  /// with 200 when the user tapped Additional Information (the sheet closes
  /// without an answer), and with the status code alone before iOS 27.2:
  /// then it asks with the usual prompt while the status is not determined,
  /// and otherwise reports the status without asking. -1 when Info.plist has
  /// no NSUserTrackingUsageDescription.
  ///
  /// The prompt is found at run time, so the package builds with SDKs older
  /// than iOS 27.2.
  @objc public static func requestExpanded(_ options: Int, done: @convention(c) (Int) -> Void) {
    let preferExpandedInterface = options & 1 != 0
    let additionalInformation = options & 2 != 0
    guard hasUsageDescription() else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      guard let method = class_getClassMethod(ATTrackingManager.self, expandedSelector) else {
        if ATTrackingManager.trackingAuthorizationStatus != .notDetermined {
          done(status())
          return
        }
        ATTrackingManager.requestTrackingAuthorization { _ in done(status()) }
        return
      }
      let request = unsafeBitCast(
        method_getImplementation(method), to: ExpandedRequest.self)
      let tapped = Flag()
      let action: (@convention(block) () -> Void)? =
        additionalInformation ? { DispatchQueue.main.async { tapped.value = true } } : nil
      request(ATTrackingManager.self, expandedSelector, preferExpandedInterface, action) { _ in
        DispatchQueue.main.async {
          let finish = { done(tapped.value ? 200 : 100 + status()) }
          // A tap on Additional Information runs the action and completes
          // with not determined; the order of the two is not documented, so
          // wait briefly for the action before reporting.
          if additionalInformation && !tapped.value
            && ATTrackingManager.trackingAuthorizationStatus == .notDetermined
          {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: finish)
          } else {
            finish()
          }
        }
      }
    }
  }

  private static func hasUsageDescription() -> Bool {
    Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") != nil
  }

  /// `+[ATTrackingManager requestTrackingAuthorizationPreferringExpandedInterface:additionalInformationAction:completionHandler:]`,
  /// iOS 27.2 and later.
  private static let expandedSelector = NSSelectorFromString(
    "requestTrackingAuthorizationPreferringExpandedInterface:additionalInformationAction:completionHandler:"
  )

  private typealias ExpandedRequest = @convention(c) (
    AnyClass, Selector, Bool, (@convention(block) () -> Void)?,
    @convention(block) (UInt) -> Void
  ) -> Void

  /// A flag that only the main queue reads and writes.
  private final class Flag {
    var value = false
  }
}
