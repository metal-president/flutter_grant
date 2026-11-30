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
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    GrantLocationGmsBridge.finish("notshown");
  }

  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    activityBinding = binding;
    GrantLocationGmsBridge.activity = binding.getActivity();
    binding.addActivityResultListener(GrantLocationGmsBridge.RESULTS);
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
    // The activity is gone for good: the dialog result will never arrive.
    GrantLocationGmsBridge.finish("notshown");
  }

  private void detach() {
    if (activityBinding != null) {
      activityBinding.removeActivityResultListener(GrantLocationGmsBridge.RESULTS);
      if (GrantLocationGmsBridge.activity == activityBinding.getActivity()) {
        GrantLocationGmsBridge.activity = null;
      }
      activityBinding = null;
    }
  }
}
