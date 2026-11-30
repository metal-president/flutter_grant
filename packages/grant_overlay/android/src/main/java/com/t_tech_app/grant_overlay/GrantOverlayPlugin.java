package com.t_tech_app.grant_overlay;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantOverlayBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantOverlayPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantOverlayBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
