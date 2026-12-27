package com.t_tech_app.grant_location_gms;

import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;

/**
 * Registration entry point required by Flutter. Dart calls {@link
 * GrantLocationGmsBridge} through JNI, not a platform channel; the plugin only
 * hands it the context, the activity and activity results.
 */
public final class GrantLocationGmsPlugin implements FlutterPlugin, ActivityAware {
  private ActivityPluginBinding activityBinding;

  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    GrantLocationGmsBridge.context = binding.getApplicationContext();
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {}

  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    activityBinding = binding;
    GrantLocationGmsBridge.attach(binding.getActivity());
    binding.addActivityResultListener(GrantLocationGmsBridge.RESULTS);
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
    binding.removeActivityResultListener(GrantLocationGmsBridge.RESULTS);
    GrantLocationGmsBridge.detach(binding.getActivity(), recreating);
  }
}
