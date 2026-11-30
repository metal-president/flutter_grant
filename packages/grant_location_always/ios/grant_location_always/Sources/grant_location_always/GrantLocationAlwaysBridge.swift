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
/// a dialog was shown.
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
  private static let requestedKey = "com.ttechapp.grant.locationAlways.requested"
  private static var requests: [LocationAlwaysRequest] = []
  private let manager = CLLocationManager()
  private var done: (@convention(c) (Int) -> Void)?
  private var resigned = false
  private var upgrade = false

  static func status() -> Int { code(CLLocationManager()) }

  static func request(_ done: @convention(c) (Int) -> Void) {
    let info = Bundle.main
    guard info.object(forInfoDictionaryKey: "NSLocationAlwaysAndWhenInUseUsageDescription") != nil,
      info.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") != nil
    else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      let request = LocationAlwaysRequest()
      requests.append(request)
      request.start(done)
    }
  }

  static func code(_ manager: CLLocationManager) -> Int {
    switch manager.authorizationStatus {
    case .notDetermined: return 0
    case .authorizedAlways: return manager.accuracyAuthorization == .reducedAccuracy ? 4 : 1
    case .authorizedWhenInUse: return UserDefaults.standard.bool(forKey: requestedKey) ? 2 : 0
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
    upgrade = manager.authorizationStatus == .authorizedWhenInUse
    manager.delegate = self
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(willResignActive),
      name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(
      self, selector: #selector(didBecomeActive),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    manager.requestAlwaysAuthorization()
    // iOS shows no dialog in some states (for example after the user already
    // answered this question): then the app never becomes inactive, and the
    // request ends with the current status.
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
      guard let self, !self.resigned else { return }
      self.finish()
    }
  }

  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if manager.authorizationStatus == .authorizedAlways
      || manager.authorizationStatus == .denied
      || manager.authorizationStatus == .restricted
    {
      finish()
    }
  }

  @objc private func willResignActive() { resigned = true }

  /// The dialog made the app inactive; once it is active again the user has
  /// answered, even with a choice that does not change the status.
  @objc private func didBecomeActive() {
    if resigned { finish() }
  }

  private func finish() {
    guard let done else { return }
    self.done = nil
    if upgrade { UserDefaults.standard.set(true, forKey: Self.requestedKey) }
    NotificationCenter.default.removeObserver(self)
    manager.delegate = nil
    // 100 more when a dialog made the app inactive: a choice that keeps
    // "while in use" leaves the status as it was.
    done(Self.code(manager) + (resigned ? 100 : 0))
    Self.requests.removeAll { $0 === self }
  }
}
