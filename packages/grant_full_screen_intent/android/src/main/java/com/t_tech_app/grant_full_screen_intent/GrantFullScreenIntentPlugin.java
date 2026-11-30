package com.t_tech_app.grant_full_screen_intent;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantFullScreenIntentBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantFullScreenIntentPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantFullScreenIntentBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
