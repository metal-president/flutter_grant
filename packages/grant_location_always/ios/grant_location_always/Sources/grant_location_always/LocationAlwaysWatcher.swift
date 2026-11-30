import CoreLocation
import Foundation

/// Keeps a location manager whose delegate reports changes. iOS calls
/// locationManagerDidChangeAuthorization when the authorization changes and
/// when location services are turned on or off.
final class LocationAlwaysWatcher: NSObject, CLLocationManagerDelegate {
  private static var watchers: [Int: LocationAlwaysWatcher] = [:]
  private static var nextId = 1
  private let engine: Int
  private let changed: @convention(c) (Int) -> Void
  private var manager: CLLocationManager?

  private init(_ engine: Int, _ changed: @escaping @convention(c) (Int) -> Void) {
    self.engine = engine
    self.changed = changed
  }

  /// Starts a watcher for the Flutter engine `engine` (see `stopEngine`).
  static func start(_ engine: Int, _ changed: @escaping @convention(c) (Int) -> Void) -> Int {
    let id = nextId
    nextId += 1
    let watcher = LocationAlwaysWatcher(engine, changed)
    watchers[id] = watcher
    DispatchQueue.main.async {
      guard watchers[id] === watcher else { return }
      let manager = CLLocationManager()
      watcher.manager = manager
      manager.delegate = watcher
    }
    return id
  }

  /// Stops at once (on the main thread, where callbacks run), so no
  /// callback reaches the caller after it returns: Dart closes the callback
  /// right after.
  static func stop(_ id: Int) {
    onMain { watchers.removeValue(forKey: id)?.manager?.delegate = nil }
  }

  /// Stops every watcher of the Flutter engine `engine`. A hot restart or a
  /// destroyed engine leaves watchers whose callbacks belong to a Dart
  /// isolate that no longer exists; calling one would end the app.
  static func stopEngine(_ engine: Int) {
    onMain {
      for (id, watcher) in watchers where watcher.engine == engine {
        watchers.removeValue(forKey: id)
        watcher.manager?.delegate = nil
      }
    }
  }

  private static func onMain(_ work: () -> Void) {
    if Thread.isMainThread {
      work()
    } else {
      DispatchQueue.main.sync(execute: work)
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    changed(0)
  }
}
