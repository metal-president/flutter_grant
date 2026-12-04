package com.t_tech_app.grant;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.UserManager;
import android.provider.Settings;
import androidx.annotation.Keep;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import io.flutter.plugin.common.PluginRegistry;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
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
 *
 * <p>The record is a file in the no-backup directory: restored on a new
 * device, it would report permissions that were never asked there as denied.
 * If a restore brings back permissions that the user declined for good, the
 * first request there reports a dialog that was not shown.
 */
@Keep
public final class GrantBridge {
  private GrantBridge() {}

  /** Receives the result of {@link #request}. */
  @Keep
  public interface ResultListener {
    /**
     * @param result one character per permission ('g' granted, 'd' denied), a
     *     colon, then 's' if a dialog was shown, 'n' if not, or 'u' if that is
     *     not known. Starts with 'e:' followed by a message if the request could
     *     not run.
     */
    void onResult(@NonNull String result);
  }

  /** Called when a watched broadcast arrives. */
  @Keep
  public interface EventListener {
    void onEvent();
  }

  static final int REQUEST_CODE = 0x4752; // "GR"
  static final int ACTIVITY_REQUEST_CODE = 0x4753;
  private static final String RECORD = "com.t_tech_app.grant.requested";
  private static final String FINE_LOCATION = "android.permission.ACCESS_FINE_LOCATION";
  private static final String COARSE_LOCATION = "android.permission.ACCESS_COARSE_LOCATION";
  @Nullable private static Set<String> requested;
  /** Whether the record file lags behind {@link #requested}. */
  private static boolean unsaved;

  @Nullable static Context context;
  @Nullable static Activity activity;

  private static final ArrayDeque<Pending> queue = new ArrayDeque<>();
  @Nullable private static Pending current;

  private static final Map<Long, Watch> receivers = new HashMap<>();
  private static long nextReceiverId = 1;
  @Nullable private static ResultListener activityListener;

  private static final class Watch {
    final long engine;
    final BroadcastReceiver receiver;

    Watch(long engine, BroadcastReceiver receiver) {
      this.engine = engine;
      this.receiver = receiver;
    }
  }

  private static final class Pending {
    final String[] permissions;
    final ResultListener listener;
    boolean[] asked;
    boolean[] rationaleBefore;
    boolean[] requestedBefore;

    /**
     * Whether the request asks for precise location while approximate
     * location is allowed (the upgrade to precise location).
     */
    boolean upgrade;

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
    Set<String> record = c == null ? null : requestedCopy(c);
    for (String name : names) {
      if (c != null && granted(c, name)) {
        out.append('g');
      } else if (record != null && record.contains(name)) {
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
    Set<String> record = requestedCopy(c);
    pending.asked = new boolean[pending.permissions.length];
    pending.rationaleBefore = new boolean[pending.permissions.length];
    pending.requestedBefore = new boolean[pending.permissions.length];
    for (int i = 0; i < pending.permissions.length; i++) {
      String name = pending.permissions[i];
      // Permissions granted before the request are not asked for, so they say
      // nothing about the dialog.
      pending.asked[i] = missing.contains(name);
      pending.rationaleBefore[i] = rationale(a, name);
      pending.requestedBefore[i] = record.contains(name);
    }
    List<String> added = remember(c, pending.permissions);
    List<String> asking = new ArrayList<>(missing);
    // Android 12 and later want approximate location in the same request as
    // precise location, also when it is allowed already (the upgrade to
    // precise location): they may ignore precise location alone.
    pending.upgrade =
        Build.VERSION.SDK_INT >= 31
            && missing.contains(FINE_LOCATION)
            && !missing.contains(COARSE_LOCATION)
            && Arrays.asList(pending.permissions).contains(COARSE_LOCATION);
    if (pending.upgrade) asking.add(COARSE_LOCATION);
    try {
      a.requestPermissions(asking.toArray(new String[0]), REQUEST_CODE);
    } catch (RuntimeException e) {
      // Nothing was asked: take back what this request added to the record.
      forget(c, added);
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
        // After a declined upgrade, the rationale flag of precise location can
        // be off whether or not Android showed the upgrade dialog (Android 15
        // turns it off at the first decline), so no dialog is not certain.
        String dialog = shown ? ":s" : pending.upgrade ? ":u" : ":n";
        finish(pending, codes(c, pending.permissions) + dialog);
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

  /**
   * Whether Android suggests explaining why the app needs any of
   * {@code permissions} (separated by newlines) before asking again. False
   * without an activity.
   */
  public static boolean shouldShowRationale(@NonNull String permissions) {
    Activity a = activity;
    if (a == null) return false;
    for (String name : split(permissions)) {
      if (rationale(a, name)) return true;
    }
    return false;
  }

  /**
   * Calls {@code listener} whenever the system broadcast {@code action}
   * arrives, until {@link #unwatch} with the returned id. {@code engine} is
   * the Flutter engine of the caller (see {@link #unwatchEngine}). Returns 0
   * if it could not register.
   */
  public static long watchBroadcast(
      long engine, @NonNull String action, @NonNull EventListener listener) {
    Context c = context;
    if (c == null) return 0;
    BroadcastReceiver receiver =
        new BroadcastReceiver() {
          @Override
          public void onReceive(Context context, Intent intent) {
            listener.onEvent();
          }
        };
    IntentFilter filter = new IntentFilter(action);
    if (Build.VERSION.SDK_INT >= 33) {
      c.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED);
    } else {
      c.registerReceiver(receiver, filter);
    }
    synchronized (receivers) {
      long id = nextReceiverId++;
      receivers.put(id, new Watch(engine, receiver));
      return id;
    }
  }

  /** Stops a {@link #watchBroadcast}. */
  public static void unwatch(long id) {
    Watch watch;
    synchronized (receivers) {
      watch = receivers.remove(id);
    }
    if (watch != null) unregister(watch.receiver);
  }

  /**
   * Stops every {@link #watchBroadcast} of the Flutter engine {@code engine},
   * including those left by a hot restart.
   */
  public static void unwatchEngine(long engine) {
    List<BroadcastReceiver> stopped = new ArrayList<>();
    synchronized (receivers) {
      Iterator<Watch> it = receivers.values().iterator();
      while (it.hasNext()) {
        Watch watch = it.next();
        if (watch.engine == engine) {
          stopped.add(watch.receiver);
          it.remove();
        }
      }
    }
    for (BroadcastReceiver receiver : stopped) unregister(receiver);
  }

  private static void unregister(BroadcastReceiver receiver) {
    Context c = context;
    if (c == null) return;
    try {
      c.unregisterReceiver(receiver);
    } catch (IllegalArgumentException e) {
      // Already unregistered.
    }
  }

  /**
   * Starts the activity {@code action} for a result. The listener receives
   * "ok", "canceled", "gone" (the activity went away, or a newer call replaced
   * this one, before an answer) or "e:" and a message. One at a time.
   */
  public static void startForResult(@NonNull String action, @NonNull ResultListener listener) {
    runOnMain(
        () -> {
          Activity a = activity;
          if (a == null) {
            listener.onResult("e:No foreground activity.");
            return;
          }
          ResultListener previous = activityListener;
          activityListener = listener;
          if (previous != null) previous.onResult("gone");
          try {
            a.startActivityForResult(new Intent(action), ACTIVITY_REQUEST_CODE);
          } catch (ActivityNotFoundException | SecurityException e) {
            activityListener = null;
            listener.onResult("e:" + e);
          }
        });
  }

  static final PluginRegistry.ActivityResultListener ACTIVITY_RESULTS =
      (requestCode, resultCode, data) -> {
        if (requestCode != ACTIVITY_REQUEST_CODE) return false;
        ResultListener listener = activityListener;
        activityListener = null;
        if (listener != null) {
          listener.onResult(resultCode == Activity.RESULT_OK ? "ok" : "canceled");
        }
        return true;
      };

  /** Ends pending requests and activity results when the activity goes away. */
  static void cancelActivityResult() {
    Pending pending;
    synchronized (queue) {
      pending = current;
    }
    if (pending != null) finish(pending, "e:The activity went away during the request.");
    ResultListener listener = activityListener;
    activityListener = null;
    if (listener != null) listener.onResult("gone");
  }

  /**
   * Opens the settings screen {@code action} with the app's package in
   * Settings.EXTRA_APP_PACKAGE, as the app notification screen expects.
   * Falls back to the app's page. False if neither could be opened.
   */
  public static boolean openSettingsForApp(@NonNull String action) {
    Context c = context;
    if (c == null) return false;
    Intent intent = new Intent(action).putExtra(Settings.EXTRA_APP_PACKAGE, c.getPackageName());
    return start(c, intent)
        || start(c, intent(c, Settings.ACTION_APPLICATION_DETAILS_SETTINGS, true));
  }

  /** Opens the app's page in the system settings. False if it could not. */
  public static boolean openAppSettings() {
    return openSettings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, true, false);
  }

  /**
   * Opens the settings screen {@code action}, with the app's package as data
   * if {@code withPackage}. If it cannot open and {@code fallBackToApp}, opens
   * the app's page in the system settings instead. False if nothing opened.
   */
  public static boolean openSettings(
      @NonNull String action, boolean withPackage, boolean fallBackToApp) {
    Context c = context;
    if (c == null) return false;
    if (start(c, intent(c, action, withPackage))) return true;
    return fallBackToApp
        && !action.equals(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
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

  /**
   * The permissions this app has requested, read from the record and kept
   * once it could be read.
   */
  private static synchronized Set<String> requested(Context c) {
    Set<String> set = requested;
    if (set != null) return set;
    set = new HashSet<>();
    // Before the first unlock, a direct-boot-aware app cannot see the file:
    // read it again once the user has unlocked.
    UserManager users = c.getSystemService(UserManager.class);
    if (users != null && !users.isUserUnlocked()) return set;
    File file = recordFile(c);
    try {
      if (file.exists()) {
        for (String name : read(file).split("\n")) {
          if (!name.isEmpty()) set.add(name);
        }
      }
    } catch (IOException e) {
      // Unreadable for now: treat as never requested, without keeping the
      // empty set, so that the next call reads the file again and nothing
      // writes over it.
      return set;
    }
    requested = set;
    return set;
  }

  /** A copy of the record, safe to read while a request adds to it. */
  private static synchronized Set<String> requestedCopy(Context c) {
    return new HashSet<>(requested(c));
  }

  /** Adds {@code names} to the record, and returns the ones it added. */
  private static synchronized List<String> remember(Context c, String[] names) {
    Set<String> set = requested(c);
    List<String> added = new ArrayList<>();
    // The file could not be read: writing would lose what it holds.
    if (requested == null) return added;
    for (String name : names) {
      if (set.add(name)) added.add(name);
    }
    // Written before the dialog shows, so a request is not lost if the app
    // is killed while it is open. A failed write is retried with the next
    // request.
    if (!added.isEmpty() || unsaved) unsaved = !write(recordFile(c), set);
    return added;
  }

  /** Removes {@code names} from the record, after a request that failed. */
  private static synchronized void forget(Context c, List<String> names) {
    Set<String> set = requested;
    if (set == null || !set.removeAll(names)) return;
    unsaved = !write(recordFile(c), set);
  }

  private static File recordFile(Context c) {
    return new File(c.getNoBackupFilesDir(), RECORD);
  }

  private static String read(File file) throws IOException {
    ByteArrayOutputStream out = new ByteArrayOutputStream();
    try (FileInputStream in = new FileInputStream(file)) {
      byte[] buffer = new byte[4096];
      int n;
      while ((n = in.read(buffer)) > 0) out.write(buffer, 0, n);
    }
    return new String(out.toByteArray(), StandardCharsets.UTF_8);
  }

  /**
   * Replaces the record file; false if it could not be written. The data is
   * synced before the rename, so a crash leaves the old file or the new one.
   * It runs once per request, before the dialog, and the file is tiny.
   */
  private static boolean write(File file, Set<String> names) {
    File temp = new File(file.getPath() + ".tmp");
    try (FileOutputStream out = new FileOutputStream(temp)) {
      out.write(String.join("\n", names).getBytes(StandardCharsets.UTF_8));
      out.getFD().sync();
    } catch (IOException e) {
      temp.delete();
      return false;
    }
    if (temp.renameTo(file)) return true;
    temp.delete();
    return false;
  }

  /** Forgets the record held in memory, for tests. */
  static synchronized void resetRecord() {
    requested = null;
    unsaved = false;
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
