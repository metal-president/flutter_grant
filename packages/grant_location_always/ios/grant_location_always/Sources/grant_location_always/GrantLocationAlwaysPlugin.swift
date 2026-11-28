import Flutter

/// Registration entry point required by Flutter. Dart calls `GrantLocationAlwaysBridge`
/// through the Objective-C runtime (FFI), not a platform channel.
public final class GrantLocationAlwaysPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keeps the bridge class linked into the app.
    _ = GrantLocationAlwaysBridge.self
  }
}
