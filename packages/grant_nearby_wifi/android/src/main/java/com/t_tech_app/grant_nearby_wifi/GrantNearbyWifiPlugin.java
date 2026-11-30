package com.t_tech_app.grant_nearby_wifi;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantNearbyWifiBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantNearbyWifiPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantNearbyWifiBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
