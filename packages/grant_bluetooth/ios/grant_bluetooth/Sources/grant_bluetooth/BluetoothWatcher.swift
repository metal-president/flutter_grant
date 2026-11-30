import CoreBluetooth
import Foundation

/// Keeps a central manager whose delegate reports state changes. Created
/// only once Bluetooth is allowed: creating one before that would show the
/// permission dialog.
final class BluetoothWatcher: NSObject, CBCentralManagerDelegate {
  private static let lock = NSLock()
  private static var watchers: [Int: BluetoothWatcher] = [:]
  private static var nextId = 1
  private let engine: Int
  private let changed: @convention(c) (Int) -> Void
  /// Guarded by `lock`: false once stopped, so no callback reaches Dart
  /// after `stop` returns (Dart closes the callback right after).
  private var active = true
  private var manager: CBCentralManager?

  private init(_ engine: Int, _ changed: @escaping @convention(c) (Int) -> Void) {
    self.engine = engine
    self.changed = changed
  }

  /// Starts a watcher for the Flutter engine `engine` (see `stopEngine`).
  /// Callable from any thread.
  static func start(_ engine: Int, _ changed: @escaping @convention(c) (Int) -> Void) -> Int {
    let watcher = BluetoothWatcher(engine, changed)
    lock.lock()
    let id = nextId
    nextId += 1
    watchers[id] = watcher
    lock.unlock()
    DispatchQueue.main.async {
      guard watcher.isActive, CBManager.authorization == .allowedAlways else { return }
      watcher.manager = CBCentralManager(
        delegate: watcher, queue: .main,
        options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }
    return id
  }

  /// Stops at once from any thread without waiting for the main thread:
  /// no callback reaches the caller after it returns.
  static func stop(_ id: Int) {
    lock.lock()
    let watcher = watchers.removeValue(forKey: id)
    watcher?.active = false
    lock.unlock()
    watcher?.release()
  }

  /// Stops every watcher of the Flutter engine `engine`. A hot restart or a
  /// destroyed engine leaves watchers whose callbacks belong to a Dart
  /// isolate that no longer exists; calling one would end the app.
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

  /// Calls Dart unless stopped. The callback only posts a message to Dart,
  /// so holding the lock while calling it cannot block.
  private func emit() {
    Self.lock.lock()
    defer { Self.lock.unlock() }
    if active { changed(0) }
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    emit()
  }
}
