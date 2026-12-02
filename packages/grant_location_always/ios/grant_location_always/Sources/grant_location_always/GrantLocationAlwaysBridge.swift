import CoreLocation
import Foundation
import UIKit

/// Location permission at all times (background), called from Dart through
/// FFIgen bindings.
///
/// Status codes: 0 not determined (also: allowed while in use and never
/// asked for always from there), 1 granted, 2 denied (also: allowed while in
/// use after asking for always from there), 3 restricted, 4 limited (approximate location only);
/// -1 when Info.plist lacks NSLocationAlwaysAndWhenInUseUsageDescription or
/// NSLocationWhenInUseUsageDescription. A request adds 100 to the code when
/// a dialog was shown, and 200 when it cannot tell (see
/// `LocationAlwaysRequest.start`).
@objc(GrantLocationAlwaysBridge)
public final class GrantLocationAlwaysBridge: NSObject {
  /// Posts to the Dart port `port` with `post` (`NativeApi.postCObject`)
  /// whenever the authorization or location services change, until `stopWatching` with the
  /// returned id. `engine` is the Flutter engine of the caller (see
  /// `stopWatchingEngine`).
  @objc public static func startWatching(
    _ engine: Int, port: Int64, post: DartPost
  ) -> Int {
    LocationAlwaysWatcher.start(engine, port, post)
  }

  @objc public static func stopWatching(_ id: Int) {
    LocationAlwaysWatcher.stop(id)
  }

  /// Stops every watcher of the Flutter engine `engine`, including those
  /// left by a hot restart.
  @objc public static func stopWatchingEngine(_ engine: Int) {
    LocationAlwaysWatcher.stopEngine(engine)
  }

  @objc public static func status() -> Int {
    return LocationAlwaysRequest.status()
  }
  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    LocationAlwaysRequest.request(done)
  }
}

/// The delegate side of `GrantLocationAlwaysBridge`: one instance per pending call.
final class LocationAlwaysRequest: NSObject, CLLocationManagerDelegate {
  private static let requestedKey = "com.t_tech_app.grant.locationAlways.requested"
  private static var requests: [LocationAlwaysRequest] = []
  private let manager = CLLocationManager()
  private var done: (@convention(c) (Int) -> Void)?
  private var resigned = false
  private var upgrade = false
  /// The authorization when the request started.
  private var initial = CLAuthorizationStatus.notDetermined
  /// Whether the request ended before the user answered a dialog that may
  /// still show; see `start`.
  private var waitingLate = false

  /// The status code. Also forgets that the app asked for always once the
  /// authorization is back to "not determined".
  static func status() -> Int {
    let manager = CLLocationManager()
    // Resetting the location and privacy settings brings back "not
    // determined", and iOS can ask about always again.
    if manager.authorizationStatus == .notDetermined, GrantRecord.integer(requestedKey) == 1 {
      GrantRecord.set(0, forKey: requestedKey)
    }
    return code(manager)
  }

  static func request(_ done: @convention(c) (Int) -> Void) {
    let info = Bundle.main
    guard info.object(forInfoDictionaryKey: "NSLocationAlwaysAndWhenInUseUsageDescription") != nil,
      info.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") != nil
    else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      // A new request replaces those still waiting for a late answer.
      for late in requests where late.waitingLate { late.end() }
      let request = LocationAlwaysRequest()
      requests.append(request)
      request.start(done)
    }
  }

  static func code(_ manager: CLLocationManager) -> Int {
    switch manager.authorizationStatus {
    case .notDetermined: return 0
    case .authorizedAlways: return manager.accuracyAuthorization == .reducedAccuracy ? 4 : 1
    case .authorizedWhenInUse: return GrantRecord.integer(requestedKey) == 1 ? 2 : 0
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  private func start(_ done: @escaping @convention(c) (Int) -> Void) {
    self.done = done
    // From "while in use", iOS asks once whether to allow always. From "not
    // determined" it first asks about "while in use", and can ask about
    // always later, so that request does not count as asking for always.
    initial = manager.authorizationStatus
    upgrade = initial == .authorizedWhenInUse
    // In the background iOS shows no dialog.
    let background = UIApplication.shared.applicationState == .background
    manager.delegate = self
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(willResignActive),
      name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(
      self, selector: #selector(didBecomeActive),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    manager.requestAlwaysAuthorization()
    // From "not determined" iOS shows the "while in use" dialog, and every
    // answer changes the status. iOS 27 keeps the app active while the
    // dialog shows, so the request waits for the new status (or for the app
    // to become active again after the dialog made it inactive) instead of
    // a time limit.
    if initial == .notDetermined && !background { return }
    // From "while in use" iOS asks about always once, and shows nothing if it
    // asked before (also when it asked on its own after a "while in use"
    // answer). Before iOS 27 the dialog makes the app inactive at once, so
    // an app still active after 2 seconds shows no dialog. iOS 27 keeps the
    // app active until the dialog closes, and "keep while in use" leaves the
    // status as it was, so the app cannot tell a showing dialog from none:
    // after 2 seconds the request ends without telling, and the answer is
    // recorded once the app becomes active again.
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
      guard let self, !self.resigned, self.done != nil else { return }
      if #available(iOS 27, *), self.upgrade { self.waitingLate = true }
      self.finish()
    }
  }

  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    let status = manager.authorizationStatus
    // iOS also calls this once with the current status when the delegate is
    // set.
    guard status != initial else { return }
    if waitingLate {
      // The answer of a dialog that outlasted the request: the watchers
      // report the new status.
      waitingLate = false
      end()
    } else if initial == .notDetermined || status == .authorizedAlways
      || status == .denied || status == .restricted
    {
      finish()
    }
  }

  @objc private func willResignActive() { resigned = true }

  /// The dialog made the app inactive (before iOS 27 as soon as it shows, on
  /// iOS 27 as it closes); once the app is active again the user has
  /// answered, even with a choice that does not change the status.
  @objc private func didBecomeActive() {
    guard resigned else { return }
    if waitingLate {
      waitingLate = false
      // The answer of a dialog that outlasted the request, or no dialog at
      // all: either way iOS will not ask about always again.
      if manager.authorizationStatus == .authorizedWhenInUse {
        GrantRecord.set(1, forKey: Self.requestedKey)
        LocationAlwaysWatcher.emitAll()
      }
      end()
    } else if initial == .notDetermined && manager.authorizationStatus == .notDetermined {
      // The new status can arrive just after the app is active again (iOS 27
      // makes the app inactive only as the dialog closes): give it a moment.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.finish() }
    } else {
      finish()
    }
  }

  private func finish() {
    guard let done else { return }
    self.done = nil
    let answered = resigned || manager.authorizationStatus != initial
    // Asked about always from "while in use", unless a dialog may still show.
    if upgrade && (answered || !waitingLate) {
      GrantRecord.set(1, forKey: Self.requestedKey)
    }
    // 100 more when the user answered a dialog (a choice that keeps "while
    // in use" leaves the status as it was), 200 when a dialog may still show.
    done(Self.code(manager) + (answered ? 100 : waitingLate ? 200 : 0))
    if !waitingLate { end() }
  }

  /// Stops listening and drops this request.
  private func end() {
    NotificationCenter.default.removeObserver(self)
    manager.delegate = nil
    Self.requests.removeAll { $0 === self }
  }
}
