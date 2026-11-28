import Flutter

/// Registration entry point required by Flutter. Dart calls the native code
/// of this package through the Objective-C runtime (FFI), not a platform
/// channel.
public final class GrantBatteryOptimizationPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {}
}
