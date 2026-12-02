import CoreLocation
import Foundation

/// Keeps a location manager whose delegate reports changes. iOS calls
/// locationManagerDidChangeAuthorization when the authorization changes and
/// when location services are turned on or off.
final class LocationAlwaysWatcher: NSObject, CLLocationManagerDelegate {
  private static let lock = NSLock()
  private static var watchers: [Int: LocationAlwaysWatcher] = [:]
  private static var nextId = 1
  private let engine: Int
  private let port: Int64
  private let post: DartPost
  /// Guarded by `lock`: false once stopped, so nothing reaches Dart after
  /// `stop` returns.
  private var active = true
  private var manager: CLLocationManager?

  private init(_ engine: Int, _ port: Int64, _ post: @escaping DartPost) {
    self.engine = engine
    self.port = port
    self.post = post
  }

  /// Starts a watcher for the Flutter engine `engine` (see `stopEngine`)
  /// that posts to the Dart port `port` with `post`. Callable from any
  /// thread.
  static func start(_ engine: Int, _ port: Int64, _ post: @escaping DartPost) -> Int {
    let watcher = LocationAlwaysWatcher(engine, port, post)
    lock.lock()
    let id = nextId
    nextId += 1
    watchers[id] = watcher
    lock.unlock()
    DispatchQueue.main.async {
      guard watcher.isActive else { return }
      let manager = CLLocationManager()
      watcher.manager = manager
      manager.delegate = watcher
    }
    return id
  }

  /// Stops at once from any thread without waiting for the main thread:
  /// nothing is posted after it returns.
  static func stop(_ id: Int) {
    lock.lock()
    let watcher = watchers.removeValue(forKey: id)
    watcher?.active = false
    lock.unlock()
    watcher?.release()
  }

  /// Stops every watcher of the Flutter engine `engine`, such as those a hot
  /// restart or a destroyed engine left behind. Their ports are closed, so
  /// they would only post messages that Dart drops.
  static func stopEngine(_ engine: Int) {
    lock.lock()
    let stopped = watchers.filter { $0.value.engine == engine }
    for (id, watcher) in stopped {
      watchers.removeValue(forKey: id)
      watcher.active = false
    }
    lock.unlock()
    for watcher in stopped.values { watcher.release() }
  }

  /// Tells every watcher to read the status again, for a change iOS does
  /// not report, such as the record of having asked for always.
  static func emitAll() {
    lock.lock()
    let all = Array(watchers.values)
    lock.unlock()
    for watcher in all { watcher.emit() }
  }

  private var isActive: Bool {
    Self.lock.lock()
    defer { Self.lock.unlock() }
    return active
  }

  /// Drops the manager on the main thread, where it was created.
  private func release() {
    DispatchQueue.main.async {
      self.manager?.delegate = nil
      self.manager = nil
    }
  }

  /// Posts to Dart unless stopped. Posting never blocks, and a port whose
  /// isolate is gone (after a hot restart) drops the message.
  private func emit() {
    Self.lock.lock()
    defer { Self.lock.unlock() }
    if active { _ = post(port, dartNull) }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    emit()
  }
}
