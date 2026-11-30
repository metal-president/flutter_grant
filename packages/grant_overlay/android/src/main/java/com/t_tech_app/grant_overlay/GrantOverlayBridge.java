package com.t_tech_app.grant_overlay;

import android.provider.Settings;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Drawing over other apps. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantOverlayBridge {
  private GrantOverlayBridge() {}

  @Nullable static Context context;

  /** Whether the app can draw over other apps. */
  public static boolean granted() {
    Context c = context;
    return c != null && Settings.canDrawOverlays(c);
  }
}
