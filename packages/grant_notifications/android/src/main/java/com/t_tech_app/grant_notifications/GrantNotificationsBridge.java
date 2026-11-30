package com.t_tech_app.grant_notifications;

import android.app.NotificationManager;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Whether notifications are on, for Android versions without the runtime permission. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantNotificationsBridge {
  private GrantNotificationsBridge() {}

  @Nullable static Context context;

  /** Whether the user allows notifications from the app. */
  public static boolean enabled() {
    Context c = context;
    if (c == null) return false;
    NotificationManager manager = c.getSystemService(NotificationManager.class);
    return manager != null && manager.areNotificationsEnabled();
  }
}
