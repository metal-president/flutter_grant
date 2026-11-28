package com.ttechapp.grant;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import androidx.annotation.Keep;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import io.flutter.plugin.common.PluginRegistry;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Runtime permissions and settings screens, called from Dart through JNIgen
 * bindings. Permission packages pass the Android permission names; this class
 * holds no permission-specific code.
 *
 * <p>Android only tells whether a permission is granted. It does not tell
 * whether the app asked before or whether the dialog can still be shown, so
 * this class remembers which permissions it requested and compares
 * shouldShowRequestPermissionRationale before and after each request.
 */
@Keep
public final class GrantBridge {
  private GrantBridge() {}

  /** Receives the result of {@link #request}. */
  @Keep
  public interface ResultListener {
    /**
     * @param result one character per permission ('g' granted, 'd' denied), a
     *     colon, then 's' if a dialog was shown or 'n' if not. Starts with 'e:'
     *     followed by a message if the request could not run.
     */
    void onResult(@NonNull String result);
  }

  static final int REQUEST_CODE = 0x4752; // "GR"
  private static final String PREFS = "com.ttechapp.grant.requested";

  @Nullable static Context context;
  @Nullable static Activity activity;

  private static final ArrayDeque<Pending> queue = new ArrayDeque<>();
  @Nullable private static Pending current;

  private static final class Pending {
    final String[] permissions;
    final ResultListener listener;
    boolean[] asked;
    boolean[] rationaleBefore;
    boolean[] requestedBefore;

    Pending(String[] permissions, ResultListener listener) {
      this.permissions = permissions;
      this.listener = listener;
    }
  }

  /** The Android version of the device (Build.VERSION.SDK_INT). */
  public static int sdkInt() {
    return Build.VERSION.SDK_INT;
  }

  /** The app's targetSdkVersion. */
  public static int targetSdk() {
    Context c = context;
    return c == null ? 0 : c.getApplicationInfo().targetSdkVersion;
  }

  /** The permissions in the app's merged manifest, separated by newlines. */
  @NonNull
  public static String declaredPermissions() {
    Context c = context;
    if (c == null) return "";
    try {
      PackageInfo info =
          c.getPackageManager().getPackageInfo(c.getPackageName(), PackageManager.GET_PERMISSIONS);
      if (info.requestedPermissions == null) return "";
      return String.join("\n", info.requestedPermissions);
    } catch (PackageManager.NameNotFoundException e) {
      return "";
    }
  }

  /**
   * The state of each permission: 'g' granted, 'n' denied and never requested
   * by this app, 'd' denied after a request.
   */
  @NonNull
  public static String states(@NonNull String permissions) {
    Context c = context;
    String[] names = split(permissions);
    StringBuilder out = new StringBuilder();
    SharedPreferences prefs = c == null ? null : prefs(c);
    for (String name : names) {
      if (c != null && granted(c, name)) {
        out.append('g');
      } else if (prefs != null && prefs.getBoolean(name, false)) {
        out.append('d');
      } else {
        out.append('n');
      }
    }
    return out.toString();
  }

  /**
   * Requests {@code permissions} (separated by newlines) with the system
   * dialog. Requests run one at a time; later ones wait.
   */
  public static void request(@NonNull String permissions, @NonNull ResultListener listener) {
    Pending pending = new Pending(split(permissions), listener);
    synchronized (queue) {
      queue.add(pending);
    }
    runOnMain(GrantBridge::next);
  }

  private static void next() {
    Pending pending;
    synchronized (queue) {
      if (current != null) return;
      pending = queue.poll();
      if (pending == null) return;
      current = pending;
    }
    Activity a = activity;
    Context c = context;
    if (a == null || c == null) {
      finish(pending, "e:No foreground activity to show the permission dialog.");
      return;
    }
    List<String> missing = new ArrayList<>();
    for (String name : pending.permissions) {
      if (!granted(c, name)) missing.add(name);
    }
    if (missing.isEmpty()) {
      finish(pending, codes(c, pending.permissions) + ":n");
      return;
    }
    SharedPreferences prefs = prefs(c);
    pending.asked = new boolean[pending.permissions.length];
    pending.rationaleBefore = new boolean[pending.permissions.length];
    pending.requestedBefore = new boolean[pending.permissions.length];
    SharedPreferences.Editor editor = prefs.edit();
    for (int i = 0; i < pending.permissions.length; i++) {
      String name = pending.permissions[i];
      // Permissions granted before the request are not asked for, so they say
      // nothing about the dialog.
      pending.asked[i] = missing.contains(name);
      pending.rationaleBefore[i] = rationale(a, name);
      pending.requestedBefore[i] = prefs.getBoolean(name, false);
      editor.putBoolean(name, true);
    }
    editor.apply();
    try {
      a.requestPermissions(missing.toArray(new String[0]), REQUEST_CODE);
    } catch (RuntimeException e) {
      finish(pending, "e:" + e);
    }
  }

  static final PluginRegistry.RequestPermissionsResultListener RESULTS =
      (requestCode, permissions, grantResults) -> {
        if (requestCode != REQUEST_CODE) return false;
        Pending pending;
        synchronized (queue) {
          pending = current;
        }
        if (pending == null) return true;
        Context c = context;
        Activity a = activity;
        if (c == null) {
          finish(pending, "e:The app was detached during the request.");
          return true;
        }
        boolean shown = false;
        for (int i = 0; i < pending.permissions.length; i++) {
          if (!pending.asked[i]) continue;
          String name = pending.permissions[i];
          boolean nowGranted = granted(c, name);
          boolean rationaleAfter = a != null && rationale(a, name);
          if (dialogShown(
              pending.requestedBefore[i], pending.rationaleBefore[i], nowGranted, rationaleAfter)) {
            shown = true;
          }
        }
        // An empty result means the request was interrupted (for example by a
        // configuration change); the user saw the dialog.
        if (grantResults.length == 0) shown = true;
        finish(pending, codes(c, pending.permissions) + (shown ? ":s" : ":n"));
        return true;
      };

  /**
   * Whether the system showed the dialog for one permission. Android shows it
   * unless the user declined the permission before and it can no longer be
   * asked for, which is when the rationale flag is off both before and after
   * a request that was not the first.
   */
  static boolean dialogShown(
      boolean requestedBefore, boolean rationaleBefore, boolean granted, boolean rationaleAfter) {
    return !requestedBefore || rationaleBefore || granted || rationaleAfter;
  }

  private static void finish(Pending pending, String result) {
    synchronized (queue) {
      if (current == pending) current = null;
    }
    pending.listener.onResult(result);
    runOnMain(GrantBridge::next);
  }

  /** Opens the app's page in the system settings. False if it could not. */
  public static boolean openAppSettings() {
    return openSettings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, true);
  }

  /**
   * Opens the settings screen {@code action}, with the app's package as data
   * if {@code withPackage}. Falls back to the app's page in the system
   * settings. False if neither could be opened.
   */
  public static boolean openSettings(@NonNull String action, boolean withPackage) {
    Context c = context;
    if (c == null) return false;
    if (start(c, intent(c, action, withPackage))) return true;
    return !action.equals(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
        && start(c, intent(c, Settings.ACTION_APPLICATION_DETAILS_SETTINGS, true));
  }

  private static Intent intent(Context c, String action, boolean withPackage) {
    Intent intent = new Intent(action);
    if (withPackage) intent.setData(Uri.fromParts("package", c.getPackageName(), null));
    return intent;
  }

  private static boolean start(Context c, Intent intent) {
    Activity a = activity;
    try {
      if (a != null) {
        a.startActivity(intent);
      } else {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        c.startActivity(intent);
      }
      return true;
    } catch (ActivityNotFoundException | SecurityException e) {
      return false;
    }
  }

  private static String codes(Context c, String[] permissions) {
    StringBuilder out = new StringBuilder();
    for (String name : permissions) out.append(granted(c, name) ? 'g' : 'd');
    return out.toString();
  }

  private static boolean granted(Context c, String name) {
    return c.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED;
  }

  private static boolean rationale(Activity a, String name) {
    return a.shouldShowRequestPermissionRationale(name);
  }

  private static SharedPreferences prefs(Context c) {
    return c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
  }

  private static String[] split(String permissions) {
    if (permissions.isEmpty()) return new String[0];
    Set<String> seen = new HashSet<>();
    List<String> out = new ArrayList<>();
    for (String name : permissions.split("\n")) {
      if (!name.isEmpty() && seen.add(name)) out.add(name);
    }
    return out.toArray(new String[0]);
  }

  private static void runOnMain(Runnable r) {
    new android.os.Handler(android.os.Looper.getMainLooper()).post(r);
  }
}
