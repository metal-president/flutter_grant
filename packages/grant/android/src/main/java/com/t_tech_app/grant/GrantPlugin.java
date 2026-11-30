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
    GrantBridge.activity = binding.getActivity();
    binding.addRequestPermissionsResultListener(GrantBridge.RESULTS);
    binding.addActivityResultListener(GrantBridge.ACTIVITY_RESULTS);
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    detach();
  }

  @Override
  public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
    onAttachedToActivity(binding);
  }

  @Override
  public void onDetachedFromActivity() {
    detach();
    // The activity is gone for good: pending results will never arrive.
    GrantBridge.cancelActivityResult();
  }

  private void detach() {
    if (activityBinding != null) {
      activityBinding.removeRequestPermissionsResultListener(GrantBridge.RESULTS);
      activityBinding.removeActivityResultListener(GrantBridge.ACTIVITY_RESULTS);
      if (GrantBridge.activity == activityBinding.getActivity()) {
        GrantBridge.activity = null;
      }
      activityBinding = null;
    }
  }
}
