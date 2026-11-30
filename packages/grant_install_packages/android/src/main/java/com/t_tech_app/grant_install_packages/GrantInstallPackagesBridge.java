package com.t_tech_app.grant_install_packages;

import android.os.Build;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Installing packages. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantInstallPackagesBridge {
  private GrantInstallPackagesBridge() {}

  @Nullable static Context context;

  /** Whether the app can install packages. Always true below Android 8. */
  public static boolean granted() {
    if (Build.VERSION.SDK_INT < 26) return true;
    Context c = context;
    return c != null && c.getPackageManager().canRequestPackageInstalls();
  }
}
