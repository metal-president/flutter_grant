import Flutter

/// Registration entry point required by Flutter. Dart calls `GrantSiriBridge`
/// through the Objective-C runtime (FFI), not a platform channel.
public final class GrantSiriPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keeps the bridge class linked into the app.
    _ = GrantSiriBridge.self
  }
}
