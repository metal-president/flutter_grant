package com.t_tech_app.grant_notifications;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantNotificationsBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context.
 */
public final class GrantNotificationsPlugin implements FlutterPlugin {
  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantNotificationsBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}
}
