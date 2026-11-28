import Flutter

/// Registration entry point required by Flutter. Dart calls `GrantFocusStatusBridge`
/// through the Objective-C runtime (FFI), not a platform channel.
public final class GrantFocusStatusPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keeps the bridge class linked into the app.
    _ = GrantFocusStatusBridge.self
  }
}
