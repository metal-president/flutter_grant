package com.t_tech_app.grant_notification_policy;

import android.app.NotificationManager;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Do Not Disturb access (notification policy). Called from Dart through JNIgen bindings. */
@Keep
public final class GrantNotificationPolicyBridge {
  private GrantNotificationPolicyBridge() {}

  @Nullable static Context context;

  /** Whether the app can change Do Not Disturb. */
  public static boolean granted() {
    Context c = context;
    if (c == null) return false;
    NotificationManager manager = c.getSystemService(NotificationManager.class);
    return manager != null && manager.isNotificationPolicyAccessGranted();
  }
}
