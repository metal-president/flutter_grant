package com.t_tech_app.grant;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;

/**
 * Registration entry point required by Flutter. Dart calls {@link GrantBridge}
 * through JNI, not a platform channel; the plugin only hands it the
 * application context, the activity and permission results.
 */
public final class GrantPlugin implements FlutterPlugin, ActivityAware {
  private ActivityPluginBinding activityBinding;

  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    GrantBridge.unwatchEngine(binding.getEngineId());
  }

  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    activityBinding = binding;
    GrantBridge.attach(binding.getActivity());
    binding.addRequestPermissionsResultListener(GrantBridge.RESULTS);
    binding.addActivityResultListener(GrantBridge.ACTIVITY_RESULTS);
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    detach(true);
  }

  @Override
  public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
    onAttachedToActivity(binding);
  }

  @Override
  public void onDetachedFromActivity() {
    detach(false);
  }

  private void detach(boolean recreating) {
    ActivityPluginBinding binding = activityBinding;
    if (binding == null) return;
    activityBinding = null;
    binding.removeRequestPermissionsResultListener(GrantBridge.RESULTS);
    binding.removeActivityResultListener(GrantBridge.ACTIVITY_RESULTS);
    GrantBridge.detach(binding.getActivity(), recreating);
  }
}
