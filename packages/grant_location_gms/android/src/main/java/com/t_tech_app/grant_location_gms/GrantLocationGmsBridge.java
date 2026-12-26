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

  /**
   * The activities of the Flutter engines, in the order they attached, with
   * one entry for each engine: two engines can share an activity. Used on the
   * main thread only.
   */
  private static final List<Activity> activities = new ArrayList<>();

  /** The request in progress. */
  @Nullable private static Request current;

  /** A check of the location settings and the dialog that follows it. */
  static final class Request {
    /** The callers who wait for the result. */
    final List<ResultListener> listeners = new ArrayList<>();
    /**
     * The activity that receives the result of the dialog; null while Android
     * recreates it.
     */
    @Nullable Activity activity;
  }

  /** Adds the activity that an engine attached to. */
  static void attach(@NonNull Activity activity) {
    activities.add(activity);
    // Android gives the result to the activity that takes the place of the one
    // it recreates.
    if (current != null && current.activity == null) current.activity = activity;
  }

  /**
   * Removes the activity that an engine detached from. Once no engine is
   * attached to it, ends the request that waits for it, unless Android is
   * {@code recreating} it: the result will never arrive.
   */
  static void detach(@NonNull Activity activity, boolean recreating) {
    activities.remove(activity);
    if (activities.contains(activity)) return;
    if (current == null || current.activity != activity) return;
    current.activity = null;
    if (!recreating) finish(current, "notshown");
  }

  /**
   * The activity to show the dialog from: the one attached last, preferably
   * one that is not closing, since Android destroys an activity only some time
   * after the one below it is back.
   */
  @Nullable
  private static Activity activity() {
    Activity last = null;
    for (Activity a : activities) {
      if (last == null || last.isFinishing() || !a.isFinishing()) last = a;
    }
    return last;
  }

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
    if (current != null) {
      current.listeners.add(listener);
      return;
    }
    Request request = begin(listener);
    Context c = context;
    Activity a = request.activity;
    if (c == null || a == null) {
      finish(request, "notshown");
      return;
    }
    if (GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(c)
        != ConnectionResult.SUCCESS) {
      finish(request, "unavailable");
      return;
    }
    int priority = highAccuracy ? Priority.PRIORITY_HIGH_ACCURACY : Priority.PRIORITY_LOW_POWER;
    LocationRequest location = new LocationRequest.Builder(priority, 10_000).build();
    LocationSettingsRequest settings =
        new LocationSettingsRequest.Builder()
            .addLocationRequest(location)
            .setAlwaysShow(true)
            .build();
    LocationServices.getSettingsClient(a)
        .checkLocationSettings(settings)
        .addOnSuccessListener(response -> finish(request, "on"))
        .addOnFailureListener(error -> resolve(request, error));
  }

  /** Makes a request for {@code listener} the one in progress. */
  static Request begin(ResultListener listener) {
    Request request = new Request();
    request.listeners.add(listener);
    request.activity = activity();
    current = request;
    return request;
  }

  /** Shows the dialog that fixes the settings, if {@code error} brings one. */
  static void resolve(Request request, Exception error) {
    // The activity went away during the check.
    if (request != current) return;
    if (error instanceof ApiException
        && ((ApiException) error).getStatusCode()
            == LocationSettingsStatusCodes.SETTINGS_CHANGE_UNAVAILABLE) {
      finish(request, "cannot");
      return;
    }
    if (!(error instanceof ResolvableApiException)) {
      finish(request, "e:" + error);
      return;
    }
    Activity a = activity();
    request.activity = a;
    if (a == null) {
      finish(request, "notshown");
      return;
    }
    try {
      ((ResolvableApiException) error).startResolutionForResult(a, REQUEST_CODE);
    } catch (IntentSender.SendIntentException e) {
      finish(request, "notshown");
    }
  }

  static final PluginRegistry.ActivityResultListener RESULTS =
      (requestCode, resultCode, data) -> {
        if (requestCode != REQUEST_CODE) return false;
        if (current != null) finish(current, resultCode == Activity.RESULT_OK ? "on" : "off");
        return true;
      };

  /** Ends {@code request}, unless it has ended already. */
  private static void finish(Request request, String result) {
    if (request != current) return;
    current = null;
    for (ResultListener listener : request.listeners) listener.onResult(result);
  }
}
