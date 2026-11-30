package com.t_tech_app.grant_notification_policy;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantNotificationPolicyBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantNotificationPolicyPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantNotificationPolicyBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
