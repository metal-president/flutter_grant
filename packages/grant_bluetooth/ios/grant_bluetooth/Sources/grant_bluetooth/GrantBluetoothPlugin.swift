import Flutter

/// Registration entry point required by Flutter. Dart calls `GrantBluetoothBridge`
/// through the Objective-C runtime (FFI), not a platform channel.
public final class GrantBluetoothPlugin: NSObject, FlutterPlugin {
  private let engine: Int

  private init(engine: Int) {
    self.engine = engine
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keeps the bridge class linked into the app.
    _ = GrantBluetoothBridge.self
    // Published so that Flutter calls detachFromEngine when the engine goes.
    registrar.publish(GrantBluetoothPlugin(engine: Int(registrar.engineIdentifier)))
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    BluetoothWatcher.stopEngine(engine)
  }
}
