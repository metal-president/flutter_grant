import CoreLocation
import Foundation
import UIKit

/// Location permission while the app is in use, called from Dart through
/// FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted,
/// 4 limited (approximate location only); -1 when Info.plist has no
/// NSLocationWhenInUseUsageDescription. Service codes: 0 on, 1 off.
@objc(GrantLocationBridge)
public final class GrantLocationBridge: NSObject {
  /// Posts to the Dart port `port` with `post` (`NativeApi.postCObject`)
  /// whenever the authorization or location services change, until `stopWatching` with the
  /// returned id. `engine` is the Flutter engine of the caller (see
  /// `stopWatchingEngine`).
  @objc public static func startWatching(
    _ engine: Int, port: Int64, post: DartPost
  ) -> Int {
    LocationWatcher.start(engine, port, post)
  }

  @objc public static func stopWatching(_ id: Int) {
    LocationWatcher.stop(id)
  }

  /// Stops every watcher of the Flutter engine `engine`, including those
  /// left by a hot restart.
  @objc public static func stopWatchingEngine(_ engine: Int) {
    LocationWatcher.stopEngine(engine)
  }

  /// Asks for precise location for this session when the user allowed
  /// approximate location only (`purposeKey` is a key of
  /// NSLocationTemporaryUsageDescriptionDictionary). Calls `done` with the
  /// status code afterwards; -1 when that key is missing from Info.plist.
  @objc public static func requestTemporaryPrecise(
    _ purposeKey: String, done: @convention(c) (Int) -> Void
  ) {
    let descriptions =
      Bundle.main.object(forInfoDictionaryKey: "NSLocationTemporaryUsageDescriptionDictionary")
      as? [String: Any]
    guard descriptions?[purposeKey] != nil else { return done(-1) }
    DispatchQueue.main.async {
      let manager = CLLocationManager()
      manager.requestTemporaryFullAccuracyAuthorization(withPurposeKey: purposeKey) { _ in
        done(LocationRequest.code(manager))
      }
    }
  }

  @objc public static func status() -> Int {
    return LocationRequest.status()
  }
  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    LocationRequest.request(done)
  }
  @objc public static func serviceStatus(_ done: @convention(c) (Int) -> Void) {
    LocationRequest.serviceStatus(done)
  }
}

/// The delegate side of `GrantLocationBridge`: one instance per pending call.
final class LocationRequest: NSObject, CLLocationManagerDelegate {
  private static var requests: [LocationRequest] = []
  private let manager = CLLocationManager()
  private var done: (@convention(c) (Int) -> Void)?
  private var resigned = false
  /// Whether iOS shows the dialog, so that the request waits for the answer.
  private var waitsForAnswer = false

  static func status() -> Int { code(CLLocationManager()) }

  static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") != nil
    else {
      done(-1)
      return
    }
    DispatchQueue.main.async {
      let request = LocationRequest()
      requests.append(request)
      request.start(done)
    }
  }

  /// Location services are read off the main thread, as Core Location asks.
  static func serviceStatus(_ done: @convention(c) (Int) -> Void) {
    DispatchQueue.global().async { done(CLLocationManager.locationServicesEnabled() ? 0 : 1) }
  }

  static func code(_ manager: CLLocationManager) -> Int {
    switch manager.authorizationStatus {
    case .notDetermined: return 0
    case .authorizedAlways, .authorizedWhenInUse:
      return manager.accuracyAuthorization == .reducedAccuracy ? 4 : 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  private func start(_ done: @escaping @convention(c) (Int) -> Void) {
    self.done = done
    manager.delegate = self
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(willResignActive),
      name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(
      self, selector: #selector(didBecomeActive),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    // In the background iOS shows no dialog.
    waitsForAnswer =
      manager.authorizationStatus == .notDetermined
      && UIApplication.shared.applicationState != .background
    manager.requestWhenInUseAuthorization()
    // From "not determined" iOS shows the dialog, and every answer changes
    // the status. iOS 27 keeps the app active while the dialog shows, so the
    // request waits for the new status instead of a time limit.
    if waitsForAnswer { return }
    // In other states iOS shows no dialog (for example after the user already
    // answered this question): then the app never becomes inactive, and the
    // request ends with the current status.
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
      guard let self, !self.resigned else { return }
      self.finish()
    }
  }

  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if manager.authorizationStatus != .notDetermined { finish() }
  }

  @objc private func willResignActive() { resigned = true }

  /// The dialog made the app inactive; once it is active again the user has
  /// answered, even with a choice that does not change the status.
  @objc private func didBecomeActive() {
    guard resigned else { return }
    // The new status can arrive just after the app is active again (iOS 27
    // makes the app inactive only as the dialog closes): give it a moment.
    if waitsForAnswer && manager.authorizationStatus == .notDetermined {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.finish() }
    } else {
      finish()
    }
  }

  private func finish() {
    guard let done else { return }
    self.done = nil
    NotificationCenter.default.removeObserver(self)
    manager.delegate = nil
    done(Self.code(manager))
    Self.requests.removeAll { $0 === self }
  }
}
