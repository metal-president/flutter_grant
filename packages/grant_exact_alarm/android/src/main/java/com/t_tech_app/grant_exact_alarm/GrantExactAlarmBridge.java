package com.t_tech_app.grant_exact_alarm;

import android.app.AlarmManager;
import android.os.Build;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Exact alarm access. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantExactAlarmBridge {
  private GrantExactAlarmBridge() {}

  @Nullable static Context context;

  /** Whether the app can schedule exact alarms. Always true below Android 12. */
  public static boolean granted() {
    if (Build.VERSION.SDK_INT < 31) return true;
    Context c = context;
    if (c == null) return false;
    AlarmManager manager = c.getSystemService(AlarmManager.class);
    return manager != null && manager.canScheduleExactAlarms();
  }
}
