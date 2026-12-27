package com.t_tech_app.grant;

import android.app.Activity;
import android.app.Application;
import android.content.ActivityNotFoundException;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import android.os.UserManager;
import android.provider.Settings;
import android.view.View;
import android.view.ViewTreeObserver;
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
import java.util.Comparator;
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
 * whether the app asked before, so this class remembers which permissions it
 * requested, in a file in the no-backup directory: restored on a new device,
 * the record would report permissions that were never asked there as denied.
 *
 * <p>Android does not tell whether a request showed the dialog either. Each
 * request watches the activity while it runs; see {@link #dialogShown}.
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

  /** Called when a watched broadcast arrives. */
  @Keep
  public interface EventListener {
    void onEvent();
  }

  static final int REQUEST_CODE = 0x4752; // "GR"
  static final int ACTIVITY_REQUEST_CODE = 0x4753;

  /**
   * How long the system screen of a request must stay in front of the app,
   * in milliseconds, before the request counts as answered by the user: the
   * user cannot read the dialog and answer it sooner, while Android answers
   * on its own in about a tenth of a second. See {@link #dialogShown}.
   */
  static final long ANSWER_MILLIS = 500;

  private static final String RECORD = "com.t_tech_app.grant.requested";
  private static final String FINE_LOCATION = "android.permission.ACCESS_FINE_LOCATION";
  private static final String COARSE_LOCATION = "android.permission.ACCESS_COARSE_LOCATION";
  @Nullable private static Set<String> requested;
  /** Whether the record file lags behind {@link #requested}. */
  private static boolean unsaved;

  @Nullable static Context context;

  /**
   * The activities of the Flutter engines, in the order they came to the
   * front, with one entry for each engine: two engines can share an activity.
   */
  private static final List<Activity> activities = new ArrayList<>();

  /** Those of {@link #activities} that are paused, so not in front. */
  private static final Set<Activity> paused = new HashSet<>();

  private static final ArrayDeque<Pending> queue = new ArrayDeque<>();
  @Nullable private static Pending current;

  private static final Map<Long, Watch> receivers = new HashMap<>();
  private static long nextReceiverId = 1;
  @Nullable private static ResultListener activityListener;
  /**
   * The activity that receives the result for {@link #activityListener}; null
   * while Android recreates it.
   */
  @Nullable private static Activity activityListenerActivity;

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
    /** Everyone who waits for the result. Guarded by {@link #queue}. */
    final List<ResultListener> listeners = new ArrayList<>();
    boolean[] asked;
    boolean[] rationaleBefore;
    /**
     * The activity that receives the result once the request runs; null while
     * Android recreates it.
     */
    @Nullable Activity activity;
    /** The activity's watch while the request runs; null when not watching. */
    @Nullable Watcher watcher;

    Pending(String[] permissions, ResultListener listener) {
      this.permissions = permissions;
      listeners.add(listener);
    }
  }

  /** Lifecycle callbacks that do nothing. */
  private abstract static class LifecycleCallbacks
      implements Application.ActivityLifecycleCallbacks {
    @Override
    public void onActivityCreated(@NonNull Activity a, @Nullable Bundle state) {}

    @Override
    public void onActivityStarted(@NonNull Activity a) {}

    @Override
    public void onActivityResumed(@NonNull Activity a) {}

    @Override
    public void onActivityPaused(@NonNull Activity a) {}

    @Override
    public void onActivityStopped(@NonNull Activity a) {}

    @Override
    public void onActivitySaveInstanceState(@NonNull Activity a, @NonNull Bundle state) {}

    @Override
    public void onActivityDestroyed(@NonNull Activity a) {}
  }

  /** Keeps {@link #activities} in order, and {@link #paused}. */
  private static final LifecycleCallbacks TRACKER =
      new LifecycleCallbacks() {
        @Override
        public void onActivityResumed(@NonNull Activity a) {
          synchronized (activities) {
            activities.sort(Comparator.comparing(other -> other == a));
            paused.remove(a);
          }
        }

        @Override
        public void onActivityPaused(@NonNull Activity a) {
          synchronized (activities) {
            if (activities.contains(a)) paused.add(a);
          }
        }
      };

  /**
   * Watches the activity during a request: whether it pauses, which it does
   * when Android starts its permission screen, and when its window loses the
   * focus to that screen.
   */
  private static final class Watcher extends LifecycleCallbacks
      implements ViewTreeObserver.OnWindowFocusChangeListener {
    final Activity activity;
    @Nullable final View decor;
    /** Whether the activity had the focus when the request started. */
    final boolean focused;
    final long start;
    long pausedAt;
    long focusLostAt;
    /**
     * The activity of the app that came to the front since the request
     * started; null if none did, or if it left again.
     */
    @Nullable Activity front;
    /** Runs when the app is in front of the system screen again. */
    @Nullable Runnable onFront;

    Watcher(Activity activity) {
      this.activity = activity;
      decor = activity.getWindow() == null ? null : activity.getWindow().peekDecorView();
      focused = activity.hasWindowFocus();
      start = SystemClock.elapsedRealtime();
      activity.getApplication().registerActivityLifecycleCallbacks(this);
      if (decor != null) decor.getViewTreeObserver().addOnWindowFocusChangeListener(this);
    }

    void stop() {
      activity.getApplication().unregisterActivityLifecycleCallbacks(this);
      if (decor != null) {
        ViewTreeObserver observer = decor.getViewTreeObserver();
        if (observer.isAlive()) observer.removeOnWindowFocusChangeListener(this);
      }
    }

    /**
     * How long the system screen has been in front of the app: since the
     * window lost the focus, else since the activity paused, else since the
     * request started.
     */
    long openMillis() {
      long from = focusLostAt != 0 ? focusLostAt : pausedAt != 0 ? pausedAt : start;
      return SystemClock.elapsedRealtime() - from;
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
      if (!hasFocus && focusLostAt == 0) focusLostAt = SystemClock.elapsedRealtime();
      if (hasFocus && onFront != null) onFront.run();
    }

    @Override
    public void onActivityPaused(@NonNull Activity a) {
      if (a == activity && pausedAt == 0) pausedAt = SystemClock.elapsedRealtime();
      if (a == front) front = null;
    }

    @Override
    public void onActivityResumed(@NonNull Activity a) {
      front = a;
      // Android also resumes an activity that it recreates behind the system
      // screen, and pauses it at once.
      runOnMain(
          () -> {
            if (front != null && onFront != null) onFront.run();
          });
    }
  }

  /** Adds the activity that an engine attached to. */
  static void attach(@NonNull Activity activity) {
    Pending pending;
    synchronized (activities) {
      if (activities.isEmpty()) {
        activity.getApplication().registerActivityLifecycleCallbacks(TRACKER);
      }
      activities.add(activity);
    }
    synchronized (queue) {
      pending = current;
    }
    // Android gives the result to the activity that takes the place of the one
    // it recreates.
    if (pending != null && pending.activity == null) pending.activity = activity;
    if (activityListener != null && activityListenerActivity == null) {
      activityListenerActivity = activity;
    }
  }

  /**
   * Removes the activity that an engine detached from. Once no engine is
   * attached to it, ends the request and the activity result that wait for it,
   * unless Android is {@code recreating} it: the results will never arrive.
   */
  static void detach(@NonNull Activity activity, boolean recreating) {
    synchronized (activities) {
      activities.remove(activity);
      if (activities.isEmpty()) {
        activity.getApplication().unregisterActivityLifecycleCallbacks(TRACKER);
      }
      if (activities.contains(activity)) return;
      paused.remove(activity);
    }
    Pending pending;
    synchronized (queue) {
      pending = current;
    }
    if (pending != null && pending.activity == activity) {
      pending.activity = null;
      if (!recreating) handOver(pending);
    }
    if (activityListener != null && activityListenerActivity == activity) {
      activityListenerActivity = null;
      if (!recreating) finishActivityResult("gone");
    }
  }

  /**
   * The activity to show dialogs and screens from: the one in front. Android
   * gives a result to an activity behind only once that one is in front again.
   * A closing activity stays attached for some time after the one below it is
   * back.
   */
  @Nullable
  private static Activity activity() {
    synchronized (activities) {
      Activity best = null;
      for (Activity a : activities) {
        if (best == null || rank(a) >= rank(best)) best = a;
      }
      return best;
    }
  }

  /**
   * How well {@code a} can show a dialog. One that is closing cannot get the
   * result. Side by side, two activities can be in front: the user is in the
   * one with the focus. The focus alone does not tell which one is in front, as
   * it follows only a moment later.
   */
  private static int rank(Activity a) {
    if (a.isFinishing()) return 0;
    if (paused.contains(a)) return 1;
    View decor = a.getWindow() == null ? null : a.getWindow().peekDecorView();
    return decor != null && decor.hasWindowFocus() ? 3 : 2;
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
   * dialog. Requests run one at a time; later ones wait. A request for the
   * same permissions as one that runs or waits gets the result of that one:
   * asking again after the user declined would show a second dialog, and
   * after that Android stops asking. Dart shares the requests of one isolate;
   * this covers other isolates and Flutter engines, and grant permissions
   * that ask for the same Android permissions.
   */
  public static void request(@NonNull String permissions, @NonNull ResultListener listener) {
    String[] names = split(permissions);
    synchronized (queue) {
      Pending same = same(names);
      if (same != null) {
        same.listeners.add(listener);
        return;
      }
      queue.add(new Pending(names, listener));
    }
    runOnMain(GrantBridge::next);
  }

  /** The request for exactly {@code names} that runs or waits, if any. */
  @Nullable
  private static Pending same(String[] names) {
    if (current != null && Arrays.equals(current.permissions, names)) return current;
    for (Pending pending : queue) {
      if (Arrays.equals(pending.permissions, names)) return pending;
    }
    return null;
  }

  private static void next() {
    Pending pending;
    synchronized (queue) {
      if (current != null) return;
      pending = queue.poll();
      if (pending == null) return;
      current = pending;
    }
    Activity a = activity();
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
    pending.asked = new boolean[pending.permissions.length];
    pending.rationaleBefore = new boolean[pending.permissions.length];
    for (int i = 0; i < pending.permissions.length; i++) {
      String name = pending.permissions[i];
      // Permissions granted before the request are not asked for, so they say
      // nothing about the dialog.
      pending.asked[i] = missing.contains(name);
      pending.rationaleBefore[i] = rationale(a, name);
    }
    List<String> added = remember(c, pending.permissions);
    List<String> asking = new ArrayList<>(missing);
    // Android 12 and later want approximate location in the same request as
    // precise location, also when it is allowed already (the upgrade to
    // precise location): they may ignore precise location alone.
    if (Build.VERSION.SDK_INT >= 31
        && missing.contains(FINE_LOCATION)
        && !missing.contains(COARSE_LOCATION)
        && Arrays.asList(pending.permissions).contains(COARSE_LOCATION)) {
      asking.add(COARSE_LOCATION);
    }
    try {
      pending.activity = a;
      pending.watcher = new Watcher(a);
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
        Activity a = activity();
        if (c == null) {
          finish(pending, "e:The app was detached during the request.");
          return true;
        }
        Watcher watcher = pending.watcher;
        boolean denied = false;
        boolean rationale = false;
        for (int i = 0; i < pending.permissions.length; i++) {
          if (!pending.asked[i]) continue;
          String name = pending.permissions[i];
          if (!granted(c, name)) denied = true;
          if (pending.rationaleBefore[i] || (a != null && rationale(a, name))) rationale = true;
        }
        // An empty result means the request was interrupted (for example by a
        // configuration change); the user saw the dialog.
        boolean shown =
            grantResults.length == 0
                || watcher == null
                || dialogShown(
                    Build.VERSION.SDK_INT,
                    watcher.focused,
                    watcher.pausedAt != 0,
                    watcher.openMillis(),
                    denied,
                    rationale);
        finish(pending, codes(c, pending.permissions) + (shown ? ":s" : ":n"));
        return true;
      };

  /**
   * Whether the system showed the dialog, from what the request saw.
   *
   * <p>Android starts its permission screen for every request, and the
   * screen answers on its own, without showing the dialog, when the system no
   * longer asks for a permission or grants it with another permission of its
   * group. Android 17 and later skip the screen instead, unless it can ask
   * for one of the permissions: the activity then does not pause. When
   * Android answers on its own, the screen closes about a tenth of a second
   * after it took the focus; the user takes longer to read the dialog and
   * answer it.
   *
   * <p>On Android 17 and later, a request where the activity (focused at the
   * start) did not pause showed no dialog, and one that paused and left a
   * permission denied showed it. Otherwise a request showed the dialog when
   * the screen stayed in front for {@link #ANSWER_MILLIS} or more, or when
   * the rationale flag of a permission was on before or after the request,
   * which Android sets only while it still asks for the permission, or after
   * the user declined it in the dialog.
   *
   * @param sdk the Android version
   * @param focused whether the activity had the window focus at the start
   * @param paused whether the activity paused during the request
   * @param openMillis how long the screen stayed in front of the app
   * @param denied whether a permission asked for is still denied
   * @param rationale whether the rationale flag of a permission asked for was
   *     on before or after the request
   */
  static boolean dialogShown(
      int sdk,
      boolean focused,
      boolean paused,
      long openMillis,
      boolean denied,
      boolean rationale) {
    if (sdk >= 37 && focused) {
      if (!paused) return false;
      if (denied) return true;
    }
    return openMillis >= ANSWER_MILLIS || rationale;
  }

  /** Ends {@code pending}, unless it has ended already. */
  private static void finish(Pending pending, String result) {
    List<ResultListener> listeners;
    synchronized (queue) {
      if (current != pending) return;
      current = null;
      listeners = new ArrayList<>(pending.listeners);
    }
    Watcher watcher = pending.watcher;
    pending.watcher = null;
    if (watcher != null) watcher.stop();
    for (ResultListener listener : listeners) listener.onResult(result);
    runOnMain(GrantBridge::next);
  }

  /**
   * Whether Android suggests explaining why the app needs any of
   * {@code permissions} (separated by newlines) before asking again. False
   * without an activity.
   */
  public static boolean shouldShowRationale(@NonNull String permissions) {
    Activity a = activity();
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
          Activity a = activity();
          if (a == null) {
            listener.onResult("e:No foreground activity.");
            return;
          }
          ResultListener previous = activityListener;
          activityListener = listener;
          activityListenerActivity = a;
          if (previous != null) previous.onResult("gone");
          try {
            a.startActivityForResult(new Intent(action), ACTIVITY_REQUEST_CODE);
          } catch (ActivityNotFoundException | SecurityException e) {
            finishActivityResult("e:" + e);
          }
        });
  }

  static final PluginRegistry.ActivityResultListener ACTIVITY_RESULTS =
      (requestCode, resultCode, data) -> {
        if (requestCode != ACTIVITY_REQUEST_CODE) return false;
        finishActivityResult(resultCode == Activity.RESULT_OK ? "ok" : "canceled");
        return true;
      };

  private static void finishActivityResult(String result) {
    ResultListener listener = activityListener;
    activityListener = null;
    activityListenerActivity = null;
    if (listener != null) listener.onResult(result);
  }

  /**
   * Goes on with the request that runs after its activity went away. Android
   * keeps the dialog open without it, but gives the result to no one: every
   * caller gets the state once the app is in front again, also those who join
   * until then. Asking again would show a second dialog, and after two denials
   * Android stops asking.
   */
  private static void handOver(Pending pending) {
    Activity a = activity();
    if (a == null) {
      finish(pending, "e:The activity went away during the request.");
      return;
    }
    Watcher before = pending.watcher;
    Runnable answer = () -> finish(pending, codes(a, pending.permissions) + ":s");
    if (a.hasWindowFocus() || (before != null && before.front != null)) {
      answer.run();
      return;
    }
    if (before != null) before.stop();
    pending.activity = a;
    pending.watcher = new Watcher(a);
    pending.watcher.onFront = answer;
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
    Activity a = activity();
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
