package com.t_tech_app.grant_battery_optimization;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantBatteryOptimizationBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantBatteryOptimizationPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantBatteryOptimizationBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
