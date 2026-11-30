package com.t_tech_app.grant_health;

import android.content.pm.PackageManager;
import android.os.Build;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Health Connect availability. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantHealthBridge {
  private GrantHealthBridge() {}

  @Nullable static Context context;

  private static final String HEALTH_CONNECT = "com.google.android.apps.healthdata";

  /**
   * Whether Health Connect can be used: part of Android 14 and later, an app
   * on earlier versions.
   */
  public static boolean healthConnectAvailable() {
    if (Build.VERSION.SDK_INT >= 34) return true;
    Context c = context;
    if (c == null) return false;
    try {
      c.getPackageManager().getPackageInfo(HEALTH_CONNECT, 0);
      return true;
    } catch (PackageManager.NameNotFoundException e) {
      return false;
    }
  }
}
