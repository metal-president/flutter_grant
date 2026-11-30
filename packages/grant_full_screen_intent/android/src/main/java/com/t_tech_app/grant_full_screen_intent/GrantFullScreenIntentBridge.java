package com.t_tech_app.grant_full_screen_intent;

import android.app.NotificationManager;
import android.os.Build;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Full-screen notifications. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantFullScreenIntentBridge {
  private GrantFullScreenIntentBridge() {}

  @Nullable static Context context;

  /** Whether the app can show full-screen notifications. Always true below Android 14. */
  public static boolean granted() {
    if (Build.VERSION.SDK_INT < 34) return true;
    Context c = context;
    if (c == null) return false;
    NotificationManager manager = c.getSystemService(NotificationManager.class);
    return manager != null && manager.canUseFullScreenIntent();
  }
}
