import CoreBluetooth
import Foundation

/// Bluetooth permission, called from Dart through FFIgen bindings.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSBluetoothAlwaysUsageDescription.
/// Service codes: 0 on, 1 off, 2 not available, 3 unknown (not allowed yet:
/// reading the state would show the permission dialog).
@objc(GrantBluetoothBridge)
public final class GrantBluetoothBridge: NSObject {
  /// Posts to the Dart port `port` with `post` (`NativeApi.postCObject`)
  /// whenever the Bluetooth state changes, until `stopWatching` with the
  /// returned id. `engine` is the Flutter engine of the caller (see
  /// `stopWatchingEngine`).
  /// Watches only once Bluetooth is allowed: creating a central manager
  /// before that would show the permission dialog.
  @objc public static func startWatching(
    _ engine: Int, port: Int64, post: DartPost
  ) -> Int {
    BluetoothWatcher.start(engine, port, post)
  }

  @objc public static func stopWatching(_ id: Int) {
    BluetoothWatcher.stop(id)
  }

  /// Stops every watcher of the Flutter engine `engine`, including those
  /// left by a hot restart.
  @objc public static func stopWatchingEngine(_ engine: Int) {
    BluetoothWatcher.stopEngine(engine)
  }

  @objc public static func status() -> Int {
    return BluetoothRequest.status()
  }
  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    BluetoothRequest.request(done)
  }
  @objc public static func serviceStatus(_ done: @convention(c) (Int) -> Void) {
    BluetoothRequest.serviceStatus(done)
  }
}

/// The delegate side of `GrantBluetoothBridge`: one instance per pending call.
final class BluetoothRequest: NSObject, CBCentralManagerDelegate {
  private static var active: [BluetoothRequest] = []
  private var manager: CBCentralManager?
  private var done: (@convention(c) (Int) -> Void)?
  private var readsService = false

  static func status() -> Int {
    switch CBManager.authorization {
    case .notDetermined: return 0
    case .allowedAlways: return 1
    case .denied: return 2
    case .restricted: return 3
    @unknown default: return 6
    }
  }

  /// Creating a central manager shows the dialog.
  static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") != nil
    else {
      done(-1)
      return
    }
    start(done, readsService: false)
  }

  static func serviceStatus(_ done: @convention(c) (Int) -> Void) {
    guard CBManager.authorization == .allowedAlways else { return done(3) }
    start(done, readsService: true)
  }

  private static func start(_ done: @escaping @convention(c) (Int) -> Void, readsService: Bool) {
    DispatchQueue.main.async {
      let bridge = BluetoothRequest()
      bridge.done = done
      bridge.readsService = readsService
      active.append(bridge)
      bridge.manager = CBCentralManager(
        delegate: bridge, queue: .main,
        options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }
  }

  public func centralManagerDidUpdateState(_ central: CBCentralManager) {
    if readsService {
      switch central.state {
      case .poweredOn: finish(0)
      case .poweredOff: finish(1)
      case .unsupported: finish(2)
      case .unauthorized: finish(3)
      case .unknown, .resetting: break  // wait for the next update
      @unknown default: finish(3)
      }
    } else if CBManager.authorization != .notDetermined {
      finish(Self.status())
    }
  }

  private func finish(_ code: Int) {
    guard let done else { return }
    self.done = nil
    manager?.delegate = nil
    manager = nil
    done(code)
    Self.active.removeAll { $0 === self }
  }
}
