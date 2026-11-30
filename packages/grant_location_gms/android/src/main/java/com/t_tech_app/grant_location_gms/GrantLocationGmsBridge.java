package com.t_tech_app.grant_location_gms;

import android.app.Activity;
import android.content.Context;
import android.content.IntentSender;
import android.os.Handler;
import android.os.Looper;
import androidx.annotation.Keep;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import com.google.android.gms.common.ConnectionResult;
import com.google.android.gms.common.GoogleApiAvailability;
import com.google.android.gms.common.api.ApiException;
import com.google.android.gms.common.api.ResolvableApiException;
import com.google.android.gms.location.LocationRequest;
import com.google.android.gms.location.LocationServices;
import com.google.android.gms.location.LocationSettingsRequest;
import com.google.android.gms.location.LocationSettingsStatusCodes;
import com.google.android.gms.location.Priority;
import io.flutter.plugin.common.PluginRegistry;
import java.util.ArrayList;
import java.util.List;

/**
 * Asks the user to turn location on with the Play Services settings dialog,
 * called from Dart through JNIgen bindings.
 */
@Keep
public final class GrantLocationGmsBridge {
  private GrantLocationGmsBridge() {}

  /** Receives the result of {@link #requestEnable}. */
  @Keep
  public interface ResultListener {
    /**
     * @param result "on" if location is on (already, or after the dialog), "off" if it stays
     *     off, "unavailable" if Play Services cannot be used, "cannot" if the device cannot
     *     turn location on (no location hardware, or a policy forbids the change), "notshown"
     *     if nothing could be shown (no activity, or it went away during the dialog), or "e:"
     *     and a message for an unexpected failure.
     */
    void onResult(@NonNull String result);
  }

  static final int REQUEST_CODE = 0x4754;

  @Nullable static Context context;
  @Nullable static Activity activity;
  /** The callers waiting for the request in progress; empty when idle. */
  private static final List<ResultListener> waiting = new ArrayList<>();

  /**
   * Checks the location settings and, if they do not meet the request, shows
   * the dialog that fixes them. Low power asks only for location to be on;
   * {@code highAccuracy} also asks for the "Google Location Accuracy"
   * improvement. A call while a request is in progress waits for it and
   * receives the same result.
   */
  public static void requestEnable(boolean highAccuracy, @NonNull ResultListener listener) {
    new Handler(Looper.getMainLooper()).post(() -> start(highAccuracy, listener));
  }

  private static void start(boolean highAccuracy, ResultListener listener) {
    waiting.add(listener);
    if (waiting.size() > 1) return;
    Context c = context;
    Activity a = activity;
    if (c == null || a == null) {
      finish("notshown");
      return;
    }
    if (GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(c)
        != ConnectionResult.SUCCESS) {
      finish("unavailable");
      return;
    }
    int priority = highAccuracy ? Priority.PRIORITY_HIGH_ACCURACY : Priority.PRIORITY_LOW_POWER;
    LocationRequest request = new LocationRequest.Builder(priority, 10_000).build();
    LocationSettingsRequest settings =
        new LocationSettingsRequest.Builder().addLocationRequest(request).setAlwaysShow(true).build();
    LocationServices.getSettingsClient(a)
        .checkLocationSettings(settings)
        .addOnSuccessListener(response -> finish("on"))
        .addOnFailureListener(
            error -> {
              if (error instanceof ApiException
                  && ((ApiException) error).getStatusCode()
                      == LocationSettingsStatusCodes.SETTINGS_CHANGE_UNAVAILABLE) {
                finish("cannot");
                return;
              }
              if (error instanceof ResolvableApiException) {
                if (activity == null) {
                  finish("notshown");
                  return;
                }
                try {
                  ((ResolvableApiException) error).startResolutionForResult(activity, REQUEST_CODE);
                  return;
                } catch (IntentSender.SendIntentException e) {
                  finish("notshown");
                  return;
                }
              }
              finish("e:" + error);
            });
  }

  static final PluginRegistry.ActivityResultListener RESULTS =
      (requestCode, resultCode, data) -> {
        if (requestCode != REQUEST_CODE) return false;
        finish(resultCode == Activity.RESULT_OK ? "on" : "off");
        return true;
      };

  /** Ends the request in progress, for example when the activity goes away. */
  static void finish(String result) {
    List<ResultListener> listeners = new ArrayList<>(waiting);
    waiting.clear();
    for (ResultListener listener : listeners) listener.onResult(result);
  }
}
