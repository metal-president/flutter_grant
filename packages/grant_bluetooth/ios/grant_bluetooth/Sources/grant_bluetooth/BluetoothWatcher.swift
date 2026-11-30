import CoreBluetooth
import Foundation

/// Keeps a central manager whose delegate reports state changes. Created
/// only once Bluetooth is allowed: creating one before that would show the
/// permission dialog.
final class BluetoothWatcher: NSObject, CBCentralManagerDelegate {
  private static var watchers: [Int: BluetoothWatcher] = [:]
  private static var nextId = 1
  private let changed: @convention(c) (Int) -> Void
  private var manager: CBCentralManager?

  private init(_ changed: @escaping @convention(c) (Int) -> Void) {
    self.changed = changed
  }

  static func start(_ changed: @escaping @convention(c) (Int) -> Void) -> Int {
    let id = nextId
    nextId += 1
    let watcher = BluetoothWatcher(changed)
    watchers[id] = watcher
    DispatchQueue.main.async {
      guard watchers[id] === watcher, CBManager.authorization == .allowedAlways else { return }
      watcher.manager = CBCentralManager(
        delegate: watcher, queue: .main,
        options: [CBCentralManagerOptionShowPowerAlertKey: false])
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

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    changed(0)
  }
}
