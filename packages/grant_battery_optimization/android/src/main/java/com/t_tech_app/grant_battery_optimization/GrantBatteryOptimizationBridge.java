package com.t_tech_app.grant_battery_optimization;

import android.os.PowerManager;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Exemption from battery optimization. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantBatteryOptimizationBridge {
  private GrantBatteryOptimizationBridge() {}

  @Nullable static Context context;

  /** Whether the app is exempt from battery optimization. */
  public static boolean granted() {
    Context c = context;
    if (c == null) return false;
    PowerManager manager = c.getSystemService(PowerManager.class);
    return manager != null && manager.isIgnoringBatteryOptimizations(c.getPackageName());
  }
}
