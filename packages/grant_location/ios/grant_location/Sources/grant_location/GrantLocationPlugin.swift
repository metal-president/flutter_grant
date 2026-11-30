import Flutter

/// Registration entry point required by Flutter. Dart calls `GrantLocationBridge`
/// through the Objective-C runtime (FFI), not a platform channel.
public final class GrantLocationPlugin: NSObject, FlutterPlugin {
  private let engine: Int

  private init(engine: Int) {
    self.engine = engine
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keeps the bridge class linked into the app.
    _ = GrantLocationBridge.self
    // Published so that Flutter calls detachFromEngine when the engine goes.
    registrar.publish(GrantLocationPlugin(engine: Int(registrar.engineIdentifier)))
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    LocationWatcher.stopEngine(engine)
  }
}
