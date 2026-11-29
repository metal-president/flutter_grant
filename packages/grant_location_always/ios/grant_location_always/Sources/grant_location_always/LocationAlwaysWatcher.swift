import CoreLocation
import Foundation

/// Keeps a location manager whose delegate reports changes. iOS calls
/// locationManagerDidChangeAuthorization when the authorization changes and
/// when location services are turned on or off.
final class LocationAlwaysWatcher: NSObject, CLLocationManagerDelegate {
  private static var watchers: [Int: LocationAlwaysWatcher] = [:]
  private static var nextId = 1
  private let changed: @convention(c) (Int) -> Void
  private var manager: CLLocationManager?

  private init(_ changed: @escaping @convention(c) (Int) -> Void) {
    self.changed = changed
  }

  static func start(_ changed: @escaping @convention(c) (Int) -> Void) -> Int {
    let id = nextId
    nextId += 1
    let watcher = LocationAlwaysWatcher(changed)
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
    let remove = { watchers.removeValue(forKey: id)?.manager?.delegate = nil }
    if Thread.isMainThread {
      remove()
    } else {
      DispatchQueue.main.sync(execute: remove)
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    changed(0)
  }
}
